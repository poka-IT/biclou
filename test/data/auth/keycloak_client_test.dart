import 'dart:convert';
import 'dart:io';

import 'package:biclou/core/error/failure.dart';
import 'package:biclou/data/auth/auth_tokens.dart';
import 'package:biclou/data/auth/keycloak_client.dart';
import 'package:biclou/data/contract/contract.dart';
import 'package:clock/clock.dart';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_http.dart';

const _realm = 'https://iam.cyclocity.fr/realms/vls-default';
const _realmPath = '/realms/vls-default';
const _authRoute = 'GET $_realmPath/protocol/openid-connect/auth';
const _loginRoute = 'POST $_realmPath/login-actions/authenticate';
const _actionPath = '$_realmPath/login-actions/required-action';
const _tokenRoute = 'POST $_realmPath/protocol/openid-connect/token';
const _logoutRoute = 'POST $_realmPath/protocol/openid-connect/logout';
const _logoutGetRoute = 'GET $_realmPath/protocol/openid-connect/logout';
const _accountRoute = 'GET $_realmPath/account';
const _redirectUri = 'https://velotoulouse.tisseo.fr/openid_connect_login';
const _clientId = 'vls-web-toulouse';

String _b64(String s) => base64Url.encode(utf8.encode(s)).replaceAll('=', '');

String _jwt(Map<String, Object?> claims) =>
    '${_b64('{"alg":"RS256","typ":"JWT"}')}.${_b64(jsonEncode(claims))}.sig';

Contract _toulouse() => Contract.fromJson(
  (readFixtureJson('contract/contract_toulouse.json')! as Map).cast<String, Object?>(),
);

/// The login page with a Keycloak error message above the form.
String _loginWithError(String message) => readFixture('keycloak/login_probe.html').replaceFirst(
  '<div id="kc-form">',
  '<div class="alert-error"><span id="input-error" aria-live="polite">$message</span></div>\n<div id="kc-form">',
);

DioException _dioError(Recorded r, DioExceptionType type, [Object? error]) =>
    DioException(requestOptions: r.options, type: type, error: error);

/// A scripted Keycloak: the authorization page, then whatever the test
/// plugs on the other routes, and a token endpoint.
final class _Keycloak {
  _Keycloak([Map<Pattern, Responder> overrides = const {}]) {
    adapter = FakeAdapter(
      routes({
        _authRoute: (r) {
          auth = r.options.uri;
          return FakeResponse.html(
            readFixture('keycloak/login.html'),
            cookies: [
              'AUTH_SESSION_ID=fake-auth-session; Version=1; Path=/realms/vls-default/; SameSite=None; Secure; HttpOnly',
              'KC_RESTART=fake-restart; Version=1; Path=/realms/vls-default/; Secure; HttpOnly',
            ],
          );
        },
        _tokenRoute: (_) => FakeResponse.json(tokenResponse()),
        _logoutRoute: (_) => const FakeResponse(204, ''),
        ...overrides,
      }),
    );
    client = KeycloakClient(userAgent: 'biclou-test', dio: Dio()..httpClientAdapter = adapter);
  }

  late final FakeAdapter adapter;
  late final KeycloakClient client;
  Uri? auth;

  String get state => auth!.queryParameters['state']!;
  String get nonce => auth!.queryParameters['nonce']!;

  Map<String, Object?> idClaims({Object? aud = _clientId, String iss = _realm, String? nonce}) => {
    'iss': iss,
    'aud': aud,
    'sub': 'f2b1c2d3-uuid',
    'nonce': nonce ?? this.nonce,
  };

  Map<String, Object?> tokenResponse({Map<String, Object?>? idClaims}) => {
    'access_token': _jwt({
      'sub': 'f2b1c2d3-uuid',
      'preferred_username': 'jean.dupont@example.org',
      'azp': _clientId,
    }),
    'expires_in': 1800,
    'refresh_expires_in': 2592000,
    'refresh_token': 'refresh-1',
    'token_type': 'Bearer',
    'id_token': _jwt(idClaims ?? this.idClaims()),
    'session_state': 'fake-session',
    'scope': 'openid email',
  };

  /// The final redirect to the contract's redirect URI.
  FakeResponse back({String code = 'fake-code', String? state}) => FakeResponse.redirect(
    '$_redirectUri?state=${state ?? this.state}&session_state=fake-session&iss=${Uri.encodeComponent(_realm)}&code=$code',
    cookies: [
      'KEYCLOAK_IDENTITY=fake-identity; Version=1; Max-Age=2592000; Path=/realms/vls-default/; Secure; HttpOnly',
      'KC_RESTART=; Version=1; Expires=Thu, 01-Jan-1970 00:00:10 GMT; Max-Age=0; Path=/realms/vls-default/; Secure; HttpOnly',
    ],
  );

  List<String> get calls => [
    for (final r in adapter.requests) '${r.method} ${r.options.uri.host}${r.path}',
  ];

  Recorded only(String route) =>
      adapter.requests.singleWhere((r) => '${r.method} ${r.path}' == route);

  Future<AuthTokens> login({String email = ' jean.dupont@example.org ', String code = '123456 '}) =>
      client.login(contract: _toulouse(), email: email, code: code, deviceId: 'device-42');
}

TypeMatcher<LoginRefused> _refused(LoginRefusal reason) =>
    isA<LoginRefused>().having((e) => e.reason, 'reason', reason);

TypeMatcher<AppFailure> _failure(FailureKind kind, [String? code]) => isA<AppFailure>()
    .having((f) => f.kind, 'kind', kind)
    .having((f) => code == null || f.code == code, 'code $code', isTrue);

void main() {
  group('authorizationRequest', () {
    test('builds the authorization URL of the web client with PKCE S256', () {
      final req = KeycloakClient(userAgent: 'biclou-test').authorizationRequest(_toulouse());
      final q = req.url.queryParameters;
      expect(req.url.toString(), startsWith('$_realm/protocol/openid-connect/auth?'));
      expect(q['client_id'], _clientId);
      expect(q['redirect_uri'], _redirectUri);
      expect(q['response_type'], 'code');
      expect(q['response_mode'], 'query');
      // offline_access: a session that outlives Keycloak's SSO session
      // limits, accepted by vls-web-toulouse and vls-web-lyon (probe of the
      // authorization endpoint, docs/api.md §2.2).
      expect(q['scope'], 'openid email offline_access');
      expect(q.containsKey('prompt'), isFalse);
      expect(q['ui_locales'], 'fr');
      expect(q['state'], req.state);
      expect(q['nonce'], req.nonce);
      expect(q['code_challenge_method'], 'S256');
      expect(q.containsKey('kc_idp_hint'), isFalse);
      expect(req.clientId, _clientId);
      expect(req.contract, 'toulouse');
      expect(req.redirectUri, _redirectUri);
    });

    test('the challenge is base64url(SHA-256(verifier)) without padding', () {
      final req = KeycloakClient(userAgent: 'biclou-test').authorizationRequest(_toulouse());
      final expected = base64Url
          .encode(sha256.convert(ascii.encode(req.verifier)).bytes)
          .replaceAll('=', '');
      expect(req.url.queryParameters['code_challenge'], expected);
      expect(req.verifier, matches(RegExp(r'^[A-Za-z0-9\-._~]{64}$')));
    });

    test('state, nonce and verifier change on every request', () {
      final kc = KeycloakClient(userAgent: 'biclou-test');
      final a = kc.authorizationRequest(_toulouse());
      final b = kc.authorizationRequest(_toulouse());
      expect(a.state, isNot(b.state));
      expect(a.nonce, isNot(b.nonce));
      expect(a.verifier, isNot(b.verifier));
    });

    test('kc_idp_hint jumps to an identity provider', () {
      final req = KeycloakClient(userAgent: 'biclou-test')
          .authorizationRequest(_toulouse(), idpHint: 'toulouse-tisseo');
      expect(req.url.queryParameters['kc_idp_hint'], 'toulouse-tisseo');
    });

    test('prompt opens another page of the flow (registration)', () {
      final req = KeycloakClient(userAgent: 'biclou-test')
          .authorizationRequest(_toulouse(), prompt: 'create');
      expect(req.url.queryParameters['prompt'], 'create');
    });

    test('offline: false asks for the base scope only', () {
      final req = KeycloakClient(userAgent: 'biclou-test')
          .authorizationRequest(_toulouse(), offline: false);
      expect(req.url.queryParameters['scope'], 'openid email');
    });

    test('isRedirect recognises the end of the flow', () {
      final req = KeycloakClient(userAgent: 'biclou-test').authorizationRequest(_toulouse());
      expect(req.isRedirect(Uri.parse('$_redirectUri?code=x&state=y')), isTrue);
      expect(req.isRedirect(Uri.parse('$_realm/login-actions/authenticate')), isFalse);
    });
  });

  group('headless login', () {
    test('page, credentials, redirect, code exchange', () async {
      late _Keycloak server;
      server = _Keycloak({_loginRoute: (_) => server.back()});
      final t0 = DateTime.utc(2026, 12, 12, 9);

      final tokens = await withClock(Clock.fixed(t0), () => server.login());

      expect(server.calls, [
        'GET iam.cyclocity.fr$_realmPath/protocol/openid-connect/auth',
        'POST iam.cyclocity.fr$_realmPath/login-actions/authenticate',
        'POST iam.cyclocity.fr$_realmPath/protocol/openid-connect/token',
      ]);

      final post = server.only(_loginRoute);
      expect(post.query, {
        'session_code': ['FAKE_SESSION_CODE'],
        'execution': ['00000000-0000-4000-8000-000000000001'],
        'client_id': ['vls-android-toulouse'],
        'tab_id': ['FAKE_TAB_ID'],
        'client_data': ['FAKE_CLIENT_DATA'],
        'kc_locale': ['fr'],
      });
      expect(post.form, {
        'credentialId': '',
        'username': 'jean.dupont@example.org',
        'password': '123456',
      });
      expect(post.header('content-type'), startsWith('application/x-www-form-urlencoded'));
      expect(post.header('cookie'), 'AUTH_SESSION_ID=fake-auth-session; KC_RESTART=fake-restart');
      expect(post.header('origin'), 'https://iam.cyclocity.fr');
      expect(post.header('user-agent'), 'biclou-test');

      final exchange = server.only(_tokenRoute).form;
      expect(exchange['grant_type'], 'authorization_code');
      expect(exchange['client_id'], _clientId);
      expect(exchange['code'], 'fake-code');
      expect(exchange['redirect_uri'], _redirectUri);
      final challenge = base64Url
          .encode(sha256.convert(ascii.encode(exchange['code_verifier']!)).bytes)
          .replaceAll('=', '');
      expect(server.auth!.queryParameters['code_challenge'], challenge);

      expect(tokens.contract, 'toulouse');
      expect(tokens.clientId, _clientId);
      expect(tokens.refreshToken, 'refresh-1');
      expect(tokens.email, 'jean.dupont@example.org');
      expect(tokens.accessExpiresAt, t0.add(const Duration(minutes: 30)));
      expect(tokens.refreshExpiresAt, t0.add(const Duration(days: 30)));
    });

    test('a client that refuses offline_access is asked again with the base scope', () async {
      late _Keycloak kc;
      final scopes = <String?>[];
      kc = _Keycloak({
        _authRoute: (r) {
          kc.auth = r.options.uri;
          final scope = r.options.uri.queryParameters['scope'];
          scopes.add(scope);
          if (scope!.contains('offline_access')) {
            // Measured shape of Keycloak's refusal of a scope (2026-12-12).
            return FakeResponse.redirect(
              '$_redirectUri?error=invalid_scope&error_description=Invalid+scopes%3A+$scope&state=${kc.state}',
            );
          }
          return FakeResponse.html(
            readFixture('keycloak/login.html'),
            cookies: ['AUTH_SESSION_ID=fake-auth-session; Path=/realms/vls-default/'],
          );
        },
        _loginRoute: (_) => kc.back(),
      });

      final tokens = await kc.login();

      expect(scopes, ['openid email offline_access', 'openid email']);
      expect(tokens.refreshToken, 'refresh-1');
    });

    test('answers the device form with its hidden fields and the device id', () async {
      late _Keycloak kc;
      kc = _Keycloak({
        _loginRoute: (_) => FakeResponse.html(readFixture('keycloak/device.html')),
        'POST $_actionPath': (_) => kc.back(),
      });

      await kc.login();

      final device = kc.only('POST $_actionPath');
      expect(device.options.uri.host, 'iam.cyclocity.fr');
      expect(device.query['session_code'], ['FAKE_SESSION_CODE_3']);
      expect(device.query['execution'], ['device-id']);
      expect(device.form, {'device_id': 'device-42', 'form_step': 'device'});
      expect(device.header('cookie'), contains('AUTH_SESSION_ID=fake-auth-session'));
      expect(kc.calls.last, 'POST iam.cyclocity.fr$_realmPath/protocol/openid-connect/token');
    });

    test('follows a redirect inside the realm before the device form', () async {
      late _Keycloak kc;
      kc = _Keycloak({
        _loginRoute: (_) => FakeResponse.redirect(
          '$_actionPath?execution=device-id',
          cookies: ['KC_RESTART=; Max-Age=0; Path=/realms/vls-default/'],
        ),
        'GET $_actionPath': (_) => FakeResponse.html(readFixture('keycloak/device.html')),
        'POST $_actionPath': (_) => kc.back(),
      });

      await kc.login();

      expect(kc.calls, [
        'GET iam.cyclocity.fr$_realmPath/protocol/openid-connect/auth',
        'POST iam.cyclocity.fr$_realmPath/login-actions/authenticate',
        'GET iam.cyclocity.fr$_actionPath',
        'POST iam.cyclocity.fr$_actionPath',
        'POST iam.cyclocity.fr$_realmPath/protocol/openid-connect/token',
      ]);
      // The expired cookie is gone from the jar.
      expect(kc.only('GET $_actionPath').header('cookie'), 'AUTH_SESSION_ID=fake-auth-session');
    });

    group('refusals', () {
      test('the login form again, with a message: bad credentials', () async {
        final kc = _Keycloak({
          _loginRoute: (_) =>
              FakeResponse.html(_loginWithError('Adresse e-mail ou code secret invalide.')),
        });
        await expectLater(
          kc.login(),
          throwsA(
            _refused(LoginRefusal.badCredentials)
                .having((e) => e.message, 'message', 'Adresse e-mail ou code secret invalide.'),
          ),
        );
        expect(kc.calls.where((c) => c.contains('/token')), isEmpty);
      });

      test('the login form with a lock message: locked', () async {
        final kc = _Keycloak({
          _loginRoute: (_) =>
              FakeResponse.html(_loginWithError('Compte temporairement désactivé.')),
        });
        await expectLater(kc.login(), throwsA(_refused(LoginRefusal.locked)));
      });

      test('the "autre appareil" page: other device', () async {
        final kc = _Keycloak({
          _loginRoute: (_) =>
              FakeResponse.html(readFixture('keycloak/other_device.html'), status: 400),
        });
        await expectLater(kc.login(), throwsA(_refused(LoginRefusal.otherDevice)));
      });

      test('the "autre appareil" page after the device form: other device', () async {
        final kc = _Keycloak({
          _loginRoute: (_) => FakeResponse.html(readFixture('keycloak/device.html')),
          'POST $_actionPath': (_) =>
              FakeResponse.html(readFixture('keycloak/other_device.html'), status: 400),
        });
        await expectLater(kc.login(), throwsA(_refused(LoginRefusal.otherDevice)));
      });

      test('any other page: needs a browser', () async {
        final kc = _Keycloak({
          _loginRoute: (_) => FakeResponse.html(readFixture('keycloak/terms.html')),
        });
        await expectLater(kc.login(), throwsA(_refused(LoginRefusal.needsBrowser)));
      });

      test('an authorization page without the login form is a bad response', () async {
        final kc = _Keycloak({
          _authRoute: (_) => FakeResponse.html(readFixture('keycloak/terms.html')),
        });
        await expectLater(kc.login(), throwsA(_failure(FailureKind.badResponse, 'kc.noForm')));
      });

      test('an error carried by the redirect: access_denied is bad credentials', () async {
        late _Keycloak kc;
        kc = _Keycloak({
          _loginRoute: (_) =>
              FakeResponse.redirect('$_redirectUri?error=access_denied&state=${kc.state}'),
        });
        await expectLater(kc.login(), throwsA(_refused(LoginRefusal.badCredentials)));
      });

      test('an expired flow (temporarily_unavailable) needs a browser', () async {
        late _Keycloak kc;
        kc = _Keycloak({
          _loginRoute: (_) => FakeResponse.redirect(
            '$_redirectUri?error=temporarily_unavailable&error_description=authentication_expired&state=${kc.state}',
          ),
        });
        await expectLater(
          kc.login(),
          throwsA(
            _refused(LoginRefusal.needsBrowser)
                .having((e) => e.message, 'message', 'authentication_expired'),
          ),
        );
      });
    });

    group('redirects stay inside the realm', () {
      test('a redirect to another host is not followed', () async {
        final kc = _Keycloak({
          _loginRoute: (_) => FakeResponse.redirect('https://evil.example/collect?next=1'),
          'GET /collect': (_) => FakeResponse.html(readFixture('keycloak/device.html')),
        });
        await expectLater(kc.login(), throwsA(_refused(LoginRefusal.needsBrowser)));
        expect(
          kc.adapter.requests.map((r) => r.options.uri.host),
          everyElement('iam.cyclocity.fr'),
        );
      });

      test('a redirect to the realm host outside the realm path is not followed', () async {
        final kc = _Keycloak({
          _loginRoute: (_) => FakeResponse.redirect('/admin/master/console/'),
          'GET /admin/master/console/': (_) =>
              FakeResponse.html(readFixture('keycloak/device.html')),
        });
        await expectLater(kc.login(), throwsA(_refused(LoginRefusal.needsBrowser)));
        expect(kc.adapter.requests.map((r) => r.path), isNot(contains('/admin/master/console/')));
      });

      test('a redirect to plain http is not followed', () async {
        final kc = _Keycloak({
          _loginRoute: (_) => FakeResponse.redirect('http://iam.cyclocity.fr$_actionPath'),
          'GET $_actionPath': (_) => FakeResponse.html(readFixture('keycloak/device.html')),
        });
        await expectLater(kc.login(), throwsA(_refused(LoginRefusal.needsBrowser)));
        expect(kc.adapter.requests.map((r) => r.options.uri.scheme), everyElement('https'));
      });

      test('the authorization request itself redirected elsewhere is refused', () async {
        final kc = _Keycloak({
          _authRoute: (_) => FakeResponse.redirect('https://evil.example/login'),
          'GET /login': (_) => FakeResponse.html(readFixture('keycloak/login.html')),
        });
        await expectLater(kc.login(), throwsA(_refused(LoginRefusal.needsBrowser)));
        expect(kc.adapter.requests, hasLength(1));
      });

      test('credentials are never posted outside the realm', () async {
        final page = readFixture('keycloak/login.html').replaceFirst(
          RegExp(r'action="https://iam\.cyclocity\.fr[^"]*"'),
          'action="https://evil.example/collect"',
        );
        final kc = _Keycloak({_authRoute: (_) => FakeResponse.html(page)});
        await expectLater(kc.login(), throwsA(anyOf(isA<LoginRefused>(), isA<AppFailure>())));
        expect(
          kc.adapter.requests.map((r) => r.options.uri.host),
          everyElement('iam.cyclocity.fr'),
        );
        expect(kc.adapter.requests.where((r) => r.method == 'POST'), isEmpty);
      });
    });

    group('transport', () {
      test('no network is offline', () async {
        final kc = _Keycloak({
          _authRoute: (r) => throw _dioError(
            r,
            DioExceptionType.connectionError,
            const SocketException('unreachable'),
          ),
        });
        await expectLater(kc.login(), throwsA(_failure(FailureKind.offline, 'kc.connectionError')));
      });

      test(
        'a connection closed before the answer is a lost connection, not a missing network',
        () async {
          // Pixel 10a, 1.0.3, on a working Wi-Fi: the device form failed 31 ms
          // after the previous answer, the second attempt passed (user report,
          // 2026-12-13).
          final kc = _Keycloak({
            _loginRoute: (_) => FakeResponse.html(readFixture('keycloak/device.html')),
            'POST $_actionPath': (r) => throw _dioError(
              r,
              DioExceptionType.connectionError,
              HttpException(
                'Connection closed before full header was received',
                uri: r.options.uri,
              ),
            ),
          });
          await expectLater(
            kc.login(),
            throwsA(_failure(FailureKind.connectionLost, 'kc.connectionError')),
          );
        },
      );

      test('every request goes out on a connection of its own', () async {
        // A kept-alive connection reused for a POST loses it (docs/api.md
        // §4.3); with no request kept alive, no idle connection is ever
        // left for the next one to take.
        late _Keycloak kc;
        kc = _Keycloak({
          _loginRoute: (_) => FakeResponse.html(readFixture('keycloak/device.html')),
          'POST $_actionPath': (_) => kc.back(),
        });
        await kc.login();
        await kc.client.refresh(await kc.login());
        expect(kc.adapter.requests.length, greaterThan(4));
        expect(
          kc.adapter.requests.map((r) => r.options.persistentConnection),
          everyElement(isFalse),
        );
      });

      test('a slow answer is a timeout', () async {
        final kc = _Keycloak({
          _loginRoute: (r) => throw _dioError(r, DioExceptionType.receiveTimeout),
        });
        await expectLater(kc.login(), throwsA(_failure(FailureKind.timeout)));
      });

      test('a bad certificate is an insecure network', () async {
        final kc = _Keycloak({
          _authRoute: (r) => throw _dioError(r, DioExceptionType.badCertificate),
        });
        await expectLater(kc.login(), throwsA(_failure(FailureKind.insecureNetwork)));
      });

      test('a TLS handshake failure is an insecure network', () async {
        final kc = _Keycloak({
          _authRoute: (r) =>
              throw _dioError(r, DioExceptionType.unknown, const HandshakeException('bad')),
        });
        await expectLater(kc.login(), throwsA(_failure(FailureKind.insecureNetwork)));
      });
    });
  });

  group('finish', () {
    late _Keycloak kc;
    late AuthorizationRequest req;

    setUp(() {
      kc = _Keycloak();
      req = kc.client.authorizationRequest(_toulouse());
      kc.auth = req.url;
    });

    test('exchanges the code of a query redirect', () async {
      final t = await kc.client.finish(req, Uri.parse('$_redirectUri?state=${req.state}&code=c1'));
      expect(kc.only(_tokenRoute).form['code'], 'c1');
      expect(t.refreshToken, 'refresh-1');
    });

    test('reads the parameters of a fragment redirect too', () async {
      await kc.client.finish(req, Uri.parse('$_redirectUri#state=${req.state}&code=c2'));
      expect(kc.only(_tokenRoute).form['code'], 'c2');
    });

    test('refuses a state that is not ours', () async {
      await expectLater(
        kc.client.finish(req, Uri.parse('$_redirectUri?state=forged&code=c1')),
        throwsA(_failure(FailureKind.badResponse, 'kc.stateMismatch')),
      );
      expect(kc.adapter.requests, isEmpty);
    });

    test('refuses a redirect without code', () async {
      await expectLater(
        kc.client.finish(req, Uri.parse('$_redirectUri?state=${req.state}')),
        throwsA(_failure(FailureKind.badResponse, 'kc.noCode')),
      );
    });

    group('id_token', () {
      Future<AuthTokens> finishWith(Map<String, Object?>? claims, {bool withIdToken = true}) {
        final k = _Keycloak({
          _tokenRoute: (_) {
            final body = kc.tokenResponse(idClaims: claims);
            if (!withIdToken) body.remove('id_token');
            return FakeResponse.json(body);
          },
        });
        return k.client.finish(req, Uri.parse('$_redirectUri?state=${req.state}&code=c'));
      }

      test('accepted with our audience, issuer and nonce', () async {
        expect(await finishWith(kc.idClaims()), isA<AuthTokens>());
      });

      test('an audience list containing our client is accepted', () async {
        expect(await finishWith(kc.idClaims(aud: [_clientId, 'account'])), isA<AuthTokens>());
      });

      test('no nonce claim, or no id_token at all, is accepted', () async {
        expect(await finishWith({...kc.idClaims()}..remove('nonce')), isA<AuthTokens>());
        expect(await finishWith(null, withIdToken: false), isA<AuthTokens>());
      });

      test('another audience is refused', () async {
        await expectLater(
          finishWith(kc.idClaims(aud: 'vls-web-lyon')),
          throwsA(_failure(FailureKind.badResponse, 'kc.idToken')),
        );
      });

      test('another issuer is refused', () async {
        await expectLater(
          finishWith(kc.idClaims(iss: 'https://evil.example/realms/vls-default')),
          throwsA(_failure(FailureKind.badResponse, 'kc.idToken')),
        );
      });

      test('another nonce is refused', () async {
        await expectLater(
          finishWith(kc.idClaims(nonce: 'replayed')),
          throwsA(_failure(FailureKind.badResponse, 'kc.idToken')),
        );
      });
    });
  });

  group('token endpoint', () {
    final current = AuthTokens(
      contract: 'toulouse',
      clientId: _clientId,
      accessToken: 'old',
      accessExpiresAt: DateTime.utc(2026, 12, 12, 9),
      refreshToken: 'refresh-old',
      refreshExpiresAt: null,
      idToken: 'id-old',
      email: 'jean.dupont@example.org',
      accountId: 'acc-1',
    );

    test('on the adapter it is given, each request on a connection of its own', () async {
      final given = FakeAdapter(
        (_) => FakeResponse.json({'access_token': 'new', 'expires_in': 1800}),
      );
      await KeycloakClient(userAgent: 'biclou-test', adapter: given).refresh(current);
      expect(given.last.method, 'POST');
      expect(given.last.options.persistentConnection, isFalse);
      expect(given.last.options.followRedirects, isFalse);
    });

    test('refresh posts the refresh token and keeps the session fields', () async {
      final kc = _Keycloak({
        _tokenRoute: (_) => FakeResponse.json({
          'access_token': 'new',
          'expires_in': 1800,
          'refresh_token': 'refresh-new',
        }),
      });
      final t = await kc.client.refresh(current);
      expect(kc.only(_tokenRoute).form, {
        'grant_type': 'refresh_token',
        'client_id': _clientId,
        'refresh_token': 'refresh-old',
      });
      expect(t.accessToken, 'new');
      expect(t.refreshToken, 'refresh-new');
      expect(t.idToken, 'id-old');
      expect(t.accountId, 'acc-1');
      expect(t.email, 'jean.dupont@example.org');
    });

    test('400 or 401 ends the session', () async {
      for (final status in [400, 401]) {
        final kc = _Keycloak({
          _tokenRoute: (_) => FakeResponse.json({
            'error': 'invalid_grant',
            'error_description': 'Session not active',
          }, status: status),
        });
        await expectLater(
          kc.client.refresh(current),
          throwsA(
            _failure(
              FailureKind.sessionExpired,
              'kc.invalid_grant',
            ).having((f) => f.serverMessage, 'serverMessage', 'Session not active'),
          ),
        );
      }
    });

    test('5xx is serviceDown and keeps the session', () async {
      final kc = _Keycloak({
        _tokenRoute: (_) =>
            const FakeResponse(503, 'Service Unavailable', contentType: 'text/html'),
      });
      await expectLater(
        kc.client.refresh(current),
        throwsA(_failure(FailureKind.serviceDown, 'kc.token')),
      );
    });

    test('200 without access_token is a bad response', () async {
      final kc = _Keycloak({
        _tokenRoute: (_) => FakeResponse.json({'token_type': 'Bearer'}),
      });
      await expectLater(kc.client.refresh(current), throwsA(_failure(FailureKind.badResponse)));
    });

    test('no network on refresh is offline, so the session is kept', () async {
      final kc = _Keycloak({
        _tokenRoute: (r) => throw _dioError(r, DioExceptionType.connectionError),
      });
      await expectLater(kc.client.refresh(current), throwsA(_failure(FailureKind.offline)));
    });

    test(
      'logout ends the browser session with the id token, then posts the refresh token',
      () async {
        final kc = _Keycloak({_logoutGetRoute: (_) => FakeResponse.html('<p>logged out</p>')});
        await kc.client.logout(current);
        expect(kc.calls, [
          'GET iam.cyclocity.fr$_realmPath/protocol/openid-connect/logout',
          'POST iam.cyclocity.fr$_realmPath/protocol/openid-connect/logout',
        ]);
        expect(kc.only(_logoutGetRoute).options.uri.queryParameters, {
          'id_token_hint': 'id-old',
          'client_id': _clientId,
        });
        expect(kc.only(_logoutRoute).form, {
          'client_id': _clientId,
          'refresh_token': 'refresh-old',
        });
      },
    );

    test('logout without an id token: the refresh token only', () async {
      final kc = _Keycloak();
      await kc.client.logout(
        AuthTokens(
          contract: 'toulouse',
          clientId: _clientId,
          accessToken: 'old',
          accessExpiresAt: DateTime.utc(2026, 12, 12, 9),
          refreshToken: 'refresh-old',
          refreshExpiresAt: null,
          idToken: null,
        ),
      );
      expect(kc.calls, ['POST iam.cyclocity.fr$_realmPath/protocol/openid-connect/logout']);
    });

    test('logout never throws', () async {
      final down = _Keycloak({
        _logoutGetRoute: (r) => throw _dioError(r, DioExceptionType.connectionError),
        _logoutRoute: (r) => throw _dioError(r, DioExceptionType.connectionError),
      });
      await down.client.logout(current);
      expect(down.calls, hasLength(2), reason: 'a failed GET still tries the POST');
    });
  });

  group('account e-mail', () {
    final tokens = AuthTokens(
      contract: 'toulouse',
      clientId: _clientId,
      accessToken: 'access-9',
      accessExpiresAt: DateTime.utc(2026, 12, 12, 9),
      refreshToken: 'r',
      refreshExpiresAt: null,
      idToken: null,
    );

    test('reads the address of the Keycloak account with the access token', () async {
      final kc = _Keycloak({
        _accountRoute: (_) => FakeResponse.json({
          'username': 'jdupont',
          'email': 'jean.dupont@example.org',
          'emailVerified': true,
        }),
      });
      expect(await kc.client.accountEmail(tokens), 'jean.dupont@example.org');
      final sent = kc.only(_accountRoute).options.headers;
      expect(sent['Authorization'], 'Bearer access-9');
      expect(sent['Accept'], 'application/json');
    });

    test('an account without address: null', () async {
      final kc = _Keycloak({
        _accountRoute: (_) => FakeResponse.json({'username': 'jdupont'}),
      });
      expect(await kc.client.accountEmail(tokens), isNull);
    });

    test('a refusal or no network is a failure, not a missing address', () async {
      final refused = _Keycloak({_accountRoute: (_) => const FakeResponse(403, '')});
      await expectLater(refused.client.accountEmail(tokens), throwsA(isA<AppFailure>()));
      final down = _Keycloak({
        _accountRoute: (r) => throw _dioError(r, DioExceptionType.connectionError),
      });
      await expectLater(down.client.accountEmail(tokens), throwsA(_failure(FailureKind.offline)));
    });
  });
}
