import 'dart:convert';
import 'dart:math' as math;

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html;

import '../../core/error/failure.dart';
import '../../core/json.dart';
import '../../core/log/log.dart';
import '../../core/log/redact.dart';
import '../api/api_config.dart';
import '../api/failure_classifier.dart';
import '../contract/contract.dart';
import 'auth_tokens.dart';

/// Why a headless login stopped.
enum LoginRefusal {
  /// Wrong e-mail or code.
  badCredentials,

  /// The account is already bound to another device (one-device policy).
  otherDevice,

  /// Keycloak asks for something the headless flow cannot do (accept new
  /// terms, update the profile, verify the e-mail...): use the web view.
  needsBrowser,

  /// Too many attempts, account locked or disabled.
  locked,
}

final class LoginRefused implements Exception {
  const LoginRefused(this.reason, [this.message]);
  final LoginRefusal reason;

  /// Keycloak's own wording, when the page carried one.
  final String? message;

  @override
  String toString() => 'LoginRefused(${reason.name}, $message)';
}

/// An authorization request prepared for a web view: the URL to open and
/// what is needed to finish once the redirect URI is reached.
final class AuthorizationRequest {
  const AuthorizationRequest({
    required this.url,
    required this.state,
    required this.nonce,
    required this.verifier,
    required this.redirectUri,
    required this.clientId,
    required this.contract,
  });

  final Uri url;
  final String state;
  final String nonce;
  final String verifier;
  final String redirectUri;
  final String clientId;
  final String contract;

  /// Whether [uri] is the end of the flow (the redirect URI).
  bool isRedirect(Uri uri) => uri.toString().startsWith(redirectUri);
}

/// OpenID Connect against the Cyclocity Keycloak realm (docs/api.md §2.2).
///
/// The headless flow reproduces what a browser does on the login page:
/// open the authorization URL, post the e-mail and code to the form, post
/// the device form if one comes, and stop at the redirect that carries the
/// authorization code, which is then exchanged with PKCE.
class KeycloakClient {
  /// [adapter] carries the requests when no [dio] is given (URLSession on
  /// iOS, dart:io elsewhere).
  KeycloakClient({required String userAgent, Dio? dio, HttpClientAdapter? adapter})
    : _dio = dio ?? (adapter == null ? Dio() : (Dio()..httpClientAdapter = adapter)) {
    _dio.options
      // Every request on a connection of its own. A kept-alive connection
      // reused for a POST loses it (docs/api.md §4.3), and dart:io hands the
      // next request any idle connection, whatever its own setting
      // (§4.5): with none kept alive, none is ever idle. Seen on the device
      // form, closed 31 ms after the previous answer on a working Wi-Fi
      // (§10.1 point 23). The cost is a TLS handshake per step of a login.
      ..persistentConnection = false
      ..connectTimeout = ApiConfig.connectTimeout
      ..receiveTimeout = ApiConfig.readTimeout
      ..sendTimeout = ApiConfig.readTimeout
      ..responseType = ResponseType.plain
      ..followRedirects = false
      ..validateStatus = ((_) => true)
      ..headers = {'User-Agent': userAgent, 'Accept-Language': 'fr-FR,fr;q=0.9,en;q=0.5'};
  }

  final Dio _dio;

  static const _base = ApiConfig.realm;
  static final _authEndpoint = Uri.parse('$_base/protocol/openid-connect/auth');
  static const _tokenEndpoint = '$_base/protocol/openid-connect/token';
  static const _logoutEndpoint = '$_base/protocol/openid-connect/logout';

  /// The authorization URL of the contract's web client, with PKCE.
  ///
  /// [offline] adds the `offline_access` scope: an offline session outlives
  /// Keycloak's SSO session limits (idle and maximum), the likely reason a
  /// session ends while the refresh token still looks valid. Accepted by
  /// `vls-web-toulouse` and `vls-web-lyon` at the authorization step
  /// (docs/api.md §2.2). [prompt] opens another page of the flow, such as
  /// `create` for the registration form.
  AuthorizationRequest authorizationRequest(
    Contract contract, {
    String? idpHint,
    String? prompt,
    bool offline = true,
  }) {
    final verifier = _random(64);
    final state = _random(24);
    final nonce = _random(24);
    final clientId = ApiConfig.keycloakClientId(contract.name);
    final challenge = base64Url
        .encode(sha256.convert(ascii.encode(verifier)).bytes)
        .replaceAll('=', '');
    final url = _authEndpoint.replace(
      queryParameters: {
        'client_id': clientId,
        'redirect_uri': contract.loginRedirectUri,
        'response_type': 'code',
        'response_mode': 'query',
        'scope': offline ? 'openid email offline_access' : 'openid email',
        'state': state,
        'nonce': nonce,
        'code_challenge': challenge,
        'code_challenge_method': 'S256',
        'ui_locales': 'fr',
        'kc_idp_hint': ?idpHint,
        'prompt': ?prompt,
      },
    );
    return AuthorizationRequest(
      url: url,
      state: state,
      nonce: nonce,
      verifier: verifier,
      redirectUri: contract.loginRedirectUri,
      clientId: clientId,
      contract: contract.name,
    );
  }

  /// Headless login with e-mail and code. Throws [LoginRefused] or
  /// [AppFailure].
  Future<AuthTokens> login({
    required Contract contract,
    required String email,
    required String code,
    required String deviceId,
  }) async {
    var req = authorizationRequest(contract);
    var jar = _CookieJar();
    log.i('auth', 'login started', {'contract': contract.name, 'client': req.clientId});

    var res = await _followKeycloak(await _get(req.url, jar, 'login page'), jar, req);
    if (_isRedirect(res, req) && _redirectError(res) == 'invalid_scope') {
      // This contract's client does not grant offline sessions.
      log.w(
        'auth',
        'offline_access refused, login with the base scope',
        data: {'client': req.clientId},
      );
      req = authorizationRequest(contract, offline: false);
      jar = _CookieJar();
      res = await _followKeycloak(await _get(req.url, jar, 'login page'), jar, req);
    }
    var page = _page(res);
    final form = page.querySelector('form#kc-form-login');
    if (form == null) {
      log.w('auth', 'login form missing', data: _pageSummary(res, page));
      throw AppFailure(FailureKind.badResponse, operation: 'login page', code: 'kc.noForm');
    }

    res = await _postForm(form, res.realUri, jar, {
      'username': email.trim(),
      'password': code.trim(),
      'credentialId': '',
    }, 'login form');
    res = await _followKeycloak(res, jar, req);

    // The device form may come once, right after the credentials.
    if (!_isRedirect(res, req)) {
      page = _page(res);
      final device = page.querySelector('form#vls-form-device-id');
      if (device != null) {
        log.i('auth', 'device form answered');
        res = await _postForm(device, res.realUri, jar, {'device_id': deviceId}, 'device form');
        res = await _followKeycloak(res, jar, req);
      }
    }

    if (!_isRedirect(res, req)) {
      throw _refusal(res, _page(res));
    }
    final location = Uri.parse(res.headers.value('location')!);
    return finish(req, location);
  }

  /// Ends a flow at the redirect URI: checks the state, exchanges the code.
  Future<AuthTokens> finish(AuthorizationRequest req, Uri redirect) async {
    final params = redirect.queryParameters.isNotEmpty
        ? redirect.queryParameters
        : Uri.splitQueryString(redirect.fragment);
    final error = params['error'];
    if (error != null) {
      log.w(
        'auth',
        'authorization error',
        data: {'error': error, 'desc': params['error_description']},
      );
      throw LoginRefused(
        error == 'access_denied' ? LoginRefusal.badCredentials : LoginRefusal.needsBrowser,
        params['error_description'],
      );
    }
    if (params['state'] != req.state) {
      throw AppFailure(FailureKind.badResponse, code: 'kc.stateMismatch', operation: 'login');
    }
    final code = params['code'];
    if (code == null) {
      throw AppFailure(FailureKind.badResponse, code: 'kc.noCode', operation: 'login');
    }
    final json = await _token({
      'grant_type': 'authorization_code',
      'client_id': req.clientId,
      'code': code,
      'redirect_uri': req.redirectUri,
      'code_verifier': req.verifier,
    }, 'code exchange');
    _checkIdToken(json.str('id_token'), req);
    final tokens = AuthTokens.fromTokenResponse(
      json,
      contract: req.contract,
      clientId: req.clientId,
    );
    log.i('auth', 'login succeeded', tokens.describe());
    return tokens;
  }

  /// Renews the access token. A 400 or 401 means the session is over.
  Future<AuthTokens> refresh(AuthTokens current) async {
    final json = await _token({
      'grant_type': 'refresh_token',
      'client_id': current.clientId,
      'refresh_token': current.refreshToken,
    }, 'refresh');
    return AuthTokens.fromTokenResponse(
      json,
      contract: current.contract,
      clientId: current.clientId,
      previous: current,
    );
  }

  /// Ends the Keycloak sessions. Best effort: the local session is dropped
  /// whatever happens here (docs/api.md §2.2, "Déconnexion").
  ///
  /// First the browser logout with `id_token_hint`, the one the official
  /// app sends and the only one said to release the device binding (DC
  /// §3.2). Then the refresh token: an `offline_access` session outlives a
  /// browser logout in Keycloak, and is closed only through its own token.
  Future<void> logout(AuthTokens tokens) async {
    final idToken = tokens.idToken;
    if (idToken != null) {
      try {
        final res = await _dio.get<String>(
          _logoutEndpoint,
          queryParameters: {'id_token_hint': idToken, 'client_id': tokens.clientId},
        );
        log.i('auth', 'logout (id token)', {'status': res.statusCode});
      } catch (e) {
        log.w('auth', 'logout (id token) request failed', error: e);
      }
    }
    try {
      final res = await _dio.post<String>(
        _logoutEndpoint,
        data: {'client_id': tokens.clientId, 'refresh_token': tokens.refreshToken},
        options: Options(contentType: Headers.formUrlEncodedContentType),
      );
      log.i('auth', 'logout (refresh token)', {'status': res.statusCode});
    } catch (e) {
      log.w('auth', 'logout (refresh token) request failed', error: e);
    }
  }

  /// The address of the Keycloak account, `GET /realms/vls-default/account`
  /// with the access token, for a username without `@` that the API refuses
  /// as account key (docs/api.md §2.3). Null when the account has none;
  /// throws an [AppFailure] when Keycloak does not answer it.
  Future<String?> accountEmail(AuthTokens tokens) async {
    const op = 'account email';
    final Response<String> res;
    try {
      res = await _dio.get<String>(
        '$_base/account',
        options: Options(
          headers: {'Authorization': 'Bearer ${tokens.accessToken}', 'Accept': 'application/json'},
        ),
      );
    } on DioException catch (e, st) {
      throw _transport(e, st, op);
    }
    final status = res.statusCode ?? 0;
    if (status != 200) {
      final f = AppFailure(
        status >= 500 ? FailureKind.serviceDown : FailureKind.badResponse,
        status: status,
        code: 'kc.account',
        operation: op,
      );
      log.failure('auth', f);
      throw f;
    }
    Object? decoded;
    try {
      decoded = jsonDecode(res.data ?? '');
    } catch (_) {}
    final email = decoded is Map ? decoded['email'] : null;
    if (email is String && email.contains('@')) return email.trim();
    log.w('auth', 'the Keycloak account has no e-mail');
    return null;
  }

  // ---------------------------------------------------------------------

  Future<Json> _token(Map<String, String> form, String op) async {
    final Response<String> res;
    try {
      res = await _dio.post<String>(
        _tokenEndpoint,
        data: form,
        options: Options(contentType: Headers.formUrlEncodedContentType),
      );
    } on DioException catch (e, st) {
      throw _transport(e, st, op);
    }
    final status = res.statusCode ?? 0;
    Json body = const {};
    try {
      final decoded = jsonDecode(res.data ?? '');
      if (decoded is Map) body = decoded.cast<String, Object?>();
    } catch (_) {}
    if (status == 200 && body.str('access_token') != null) return body;
    final code = body.str('error');
    final f = AppFailure(
      status == 400 || status == 401
          ? FailureKind.sessionExpired
          : status >= 500
          ? FailureKind.serviceDown
          : FailureKind.badResponse,
      status: status,
      code: code == null ? 'kc.token' : 'kc.$code',
      serverMessage: body.str('error_description'),
      operation: 'token $op',
    );
    log.failure('auth', f);
    throw f;
  }

  void _checkIdToken(String? idToken, AuthorizationRequest req) {
    // Received straight from the token endpoint over TLS: per OpenID Connect
    // Core §3.1.3.7 the TLS server check stands in for the signature check.
    if (idToken == null) return;
    final claims = jwtClaims(idToken);
    final aud = claims['aud'];
    final audOk = aud == req.clientId || (aud is List && aud.contains(req.clientId));
    final issOk = claims.str('iss') == _base;
    final nonceOk = claims.str('nonce') == null || claims.str('nonce') == req.nonce;
    if (!audOk || !issOk || !nonceOk) {
      log.e('auth', 'id_token rejected', data: {'aud': audOk, 'iss': issOk, 'nonce': nonceOk});
      throw AppFailure(FailureKind.badResponse, code: 'kc.idToken', operation: 'login');
    }
  }

  Future<Response<String>> _get(Uri url, _CookieJar jar, String op) async {
    try {
      final res = await _dio.getUri<String>(url, options: Options(headers: jar.header(url)));
      jar.store(url, res.headers);
      log.d('auth', 'GET ${redactUrl(url.path)} -> ${res.statusCode}');
      return res;
    } on DioException catch (e, st) {
      throw _transport(e, st, op);
    }
  }

  Future<Response<String>> _postForm(
    dom.Element form,
    Uri pageUrl,
    _CookieJar jar,
    Map<String, String> fields,
    String op,
  ) async {
    final action = form.attributes['action'];
    if (action == null) {
      throw AppFailure(FailureKind.badResponse, code: 'kc.noAction', operation: op);
    }
    // package:html has already decoded the entities of the attribute.
    final url = pageUrl.resolve(action);
    if (!_inRealm(url)) {
      log.w(
        'auth',
        '$op posts outside the realm, refused',
        data: {'host': url.host, 'path': url.path},
      );
      throw const LoginRefused(LoginRefusal.needsBrowser);
    }
    final data = <String, String>{
      for (final input in form.querySelectorAll('input[type=hidden]'))
        ?input.attributes['name']: input.attributes['value'] ?? '',
      ...fields,
    };
    try {
      final res = await _dio.postUri<String>(
        url,
        data: data,
        options: Options(
          contentType: Headers.formUrlEncodedContentType,
          headers: {...jar.header(url), 'Origin': '${url.scheme}://${url.host}'},
        ),
      );
      jar.store(url, res.headers);
      log.i('auth', '$op posted', {'status': res.statusCode, 'path': url.path});
      return res;
    } on DioException catch (e, st) {
      throw _transport(e, st, op);
    }
  }

  /// Follows redirects that stay inside Keycloak, stops at the client's
  /// redirect URI or at a page. A redirect anywhere else (another host, an
  /// identity provider, plain http) is left to the web view.
  Future<Response<String>> _followKeycloak(
    Response<String> res,
    _CookieJar jar,
    AuthorizationRequest req,
  ) async {
    var current = res;
    for (var hops = 0; hops < 8; hops++) {
      final status = current.statusCode ?? 0;
      final location = current.headers.value('location');
      if (status < 300 || status >= 400 || location == null) return current;
      if (location.startsWith(req.redirectUri)) return current;
      final next = current.realUri.resolve(location);
      if (!_inRealm(next)) {
        log.w(
          'auth',
          'redirect outside the realm, refused',
          data: {'host': next.host, 'path': next.path},
        );
        throw const LoginRefused(LoginRefusal.needsBrowser);
      }
      current = await _get(next, jar, 'redirect');
    }
    return current;
  }

  static final _realmUri = Uri.parse(_base);

  /// Whether [url] is a page of the realm, over https: the only place the
  /// headless flow sends cookies and credentials to.
  static bool _inRealm(Uri url) =>
      url.scheme == 'https' &&
      url.host == _realmUri.host &&
      url.port == _realmUri.port &&
      url.path.startsWith('${_realmUri.path}/');

  bool _isRedirect(Response<String> res, AuthorizationRequest req) {
    final location = res.headers.value('location');
    final status = res.statusCode ?? 0;
    return status >= 300 &&
        status < 400 &&
        location != null &&
        location.startsWith(req.redirectUri);
  }

  /// The `error` parameter of a redirect to the redirect URI, if any.
  static String? _redirectError(Response<String> res) {
    final location = res.headers.value('location');
    return location == null ? null : Uri.tryParse(location)?.queryParameters['error'];
  }

  dom.Document _page(Response<String> res) => html.parse(res.data ?? '');

  LoginRefused _refusal(Response<String> res, dom.Document page) {
    final message = _feedback(page);
    final text = (page.body?.text ?? '').toLowerCase();
    final summary = _pageSummary(res, page)..['feedback'] = message;
    if (text.contains('autre appareil') || text.contains('another device')) {
      log.w('auth', 'login refused: other device', data: summary);
      return LoginRefused(LoginRefusal.otherDevice, message);
    }
    if (page.querySelector('form#kc-form-login') != null) {
      final lower = (message ?? '').toLowerCase();
      final locked =
          lower.contains('désactivé') ||
          lower.contains('disabled') ||
          lower.contains('bloqué') ||
          lower.contains('locked') ||
          lower.contains('temporairement');
      log.w('auth', 'login refused: credentials', data: summary);
      return LoginRefused(locked ? LoginRefusal.locked : LoginRefusal.badCredentials, message);
    }
    log.w('auth', 'login needs a browser', data: summary);
    return LoginRefused(LoginRefusal.needsBrowser, message);
  }

  String? _feedback(dom.Document page) {
    for (final selector in const [
      '.kc-feedback-text',
      '#input-error',
      '.alert-error',
      '.vls-error',
      '[class*=error]',
    ]) {
      final t = page.querySelector(selector)?.text.trim();
      if (t != null && t.isNotEmpty) return t.replaceAll(RegExp(r'\s+'), ' ');
    }
    return null;
  }

  Map<String, Object?> _pageSummary(Response<String> res, dom.Document page) => {
    'status': res.statusCode,
    'path': res.realUri.path,
    'title': page.querySelector('title')?.text.trim(),
    'forms': [for (final f in page.querySelectorAll('form')) f.id],
    'h1': page.querySelector('h1')?.text.trim(),
  };

  /// Same classification as the API's (`classifyTransport`): a missing
  /// network, a lost connection and a refused one each keep their words.
  /// A connection error with no readable cause stays a network failure, so
  /// that a refresh that fails on it keeps the session.
  AppFailure _transport(DioException e, StackTrace st, String op) {
    final kind = switch (classifyTransport(e).kind) {
      FailureKind.unexpected when e.type == DioExceptionType.connectionError => FailureKind.offline,
      final k => k,
    };
    final f = AppFailure(
      kind,
      code: 'kc.${e.type.name}',
      operation: op,
      cause: e.error ?? e,
      stack: st,
    );
    log.failure('auth', f);
    return f;
  }

  static final _rng = math.Random.secure();
  static const _chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~';

  static String _random(int length) => String.fromCharCodes(
    List.generate(length, (_) => _chars.codeUnitAt(_rng.nextInt(_chars.length))),
  );
}

/// Cookies of one login attempt. Keycloak keeps its state in a handful of
/// host cookies (`AUTH_SESSION_ID`, `KC_RESTART`...); path and domain rules
/// are not needed for a single host.
final class _CookieJar {
  final _cookies = <String, String>{};

  Map<String, String> header(Uri url) => _cookies.isEmpty
      ? const {}
      : {'Cookie': _cookies.entries.map((e) => '${e.key}=${e.value}').join('; ')};

  void store(Uri url, Headers headers) {
    for (final raw in headers['set-cookie'] ?? const <String>[]) {
      final first = raw.split(';').first;
      final eq = first.indexOf('=');
      if (eq <= 0) continue;
      final name = first.substring(0, eq).trim();
      final value = first.substring(eq + 1).trim();
      final lower = raw.toLowerCase();
      final expired =
          lower.contains('max-age=0') ||
          lower.contains('expires=thu, 01-jan-1970') ||
          value.isEmpty;
      if (expired) {
        _cookies.remove(name);
      } else {
        _cookies[name] = value;
      }
    }
  }
}
