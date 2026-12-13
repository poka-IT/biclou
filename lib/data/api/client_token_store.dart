import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:dio/dio.dart';

import '../../core/error/failure.dart';
import '../../core/log/log.dart';
import 'api_config.dart';
import 'failure_classifier.dart';
import 'routes.dart';

/// Persistence hooks, so the store stays free of plugins (and testable).
typedef LoadText = Future<String?> Function();
typedef SaveText = Future<void> Function(String? value);

/// The `Taknv1` client token: obtained from the public client code and key,
/// renewed with its refresh token, cached on disk so a cold start does not
/// wait for it, and fetched once at a time (single flight).
class ClientTokenStore {
  ClientTokenStore({required this._dio, required this.load, required this.save}) {
    _dio.options
      ..baseUrl = ApiConfig.baseUrl
      ..connectTimeout = ApiConfig.connectTimeout
      ..receiveTimeout = ApiConfig.readTimeout
      ..validateStatus = ((_) => true);
  }

  final Dio _dio;
  final LoadText load;
  final SaveText save;

  String? _access;
  String? _refresh;
  DateTime _expiresAt = DateTime.fromMillisecondsSinceEpoch(0);
  Future<String>? _inflight;
  bool _restored = false;

  Future<String> token() {
    if (_access != null && _fresh) return Future.value(_access);
    return _inflight ??= _obtain().whenComplete(() => _inflight = null);
  }

  /// Forces the next [token] call to renew (after a 401).
  void invalidate() => _expiresAt = DateTime.fromMillisecondsSinceEpoch(0);

  bool get _fresh => clock.now().isBefore(_expiresAt.subtract(ApiConfig.clientTokenMargin));

  Future<String> _obtain() async {
    if (!_restored) {
      _restored = true;
      try {
        final cached = await load();
        if (cached != null) {
          final json = jsonDecode(cached) as Map<String, Object?>;
          _set(json['accessToken'] as String?, json['refreshToken'] as String?);
          if (_access != null && _fresh) return _access!;
        }
      } catch (e) {
        log.w('auth', 'client token cache unreadable', error: e);
      }
    }
    if (_refresh != null) {
      try {
        return await _request(Routes.accessTokens.at(), {'refreshToken': _refresh}, 'renew');
      } on AppFailure catch (f) {
        if (f.isNetwork) rethrow;
        log.i('auth', 'client token renewal refused, requesting a new one');
      }
    }
    return _request(Routes.clientTokens.at({'environment': 'PRD'}), {
      'code': ApiConfig.clientCode,
      'key': ApiConfig.clientKey,
    }, 'create');
  }

  /// Sends [body] on [call], in its route's shape (no `Accept`, a JSON
  /// `Content-Type`, as the Android app).
  Future<String> _request(RouteCall call, Map<String, Object?> body, String what) async {
    final route = call.route;
    final Response<String> res;
    try {
      res = await _dio.request<String>(
        call.path,
        data: jsonEncode(body),
        options: Options(
          method: route.method,
          headers: {'Accept': ?route.accept},
          contentType: route.contentType,
          responseType: ResponseType.plain,
        ),
      );
    } on DioException catch (e, st) {
      final t = classifyTransport(e);
      final f = AppFailure(
        t.kind,
        code: 'clientToken.${t.code}',
        operation: 'client token $what',
        cause: e.error ?? e,
        stack: st,
      );
      log.failure('auth', f);
      throw f;
    }
    final status = res.statusCode ?? 0;
    if (status < 200 || status >= 300) {
      final f = AppFailure(
        status >= 500 ? FailureKind.serviceDown : FailureKind.forbidden,
        status: status,
        code: res.headers.value('bloot-error-code'),
        operation: 'client token $what',
        serverMessage: res.data,
      );
      log.failure('auth', f);
      throw f;
    }
    Object? decoded;
    try {
      decoded = jsonDecode(res.data ?? '{}');
    } on FormatException {
      // A Wi-Fi portal or a proxy answering 200 with a page.
    }
    if (decoded is! Map || decoded['accessToken'] is! String) {
      throw AppFailure(
        FailureKind.badResponse,
        status: status,
        code: decoded is Map ? 'clientToken.noAccessToken' : 'clientToken.notJson',
        operation: 'client token $what',
      );
    }
    _set(decoded['accessToken'] as String?, decoded['refreshToken'] as String?);
    final access = _access!;
    log.i('auth', 'client token $what', {'expiresAt': _expiresAt.toIso8601String()});
    unawaited(save(jsonEncode({'accessToken': _access, 'refreshToken': _refresh})));
    return access;
  }

  void _set(String? access, String? refresh) {
    _access = access;
    _refresh = refresh ?? _refresh;
    _expiresAt =
        (access == null ? null : jwtExpiry(access)) ??
        clock.now().add(ApiConfig.clientTokenLifetime);
  }
}

/// Reads `exp` from a JWT whose payload may be DEF-compressed (`zip: DEF`,
/// as the client token is). Returns null when unreadable.
DateTime? jwtExpiry(String jwt) {
  try {
    final parts = jwt.split('.');
    if (parts.length < 2) return null;
    final header = jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(parts[0]))));
    List<int> payload = base64Url.decode(base64Url.normalize(parts[1]));
    if (header is Map && header['zip'] == 'DEF') {
      payload = _inflate(payload);
    }
    final claims = jsonDecode(utf8.decode(payload));
    final exp = claims is Map ? claims['exp'] : null;
    if (exp is num) return DateTime.fromMillisecondsSinceEpoch(exp.toInt() * 1000);
  } catch (_) {}
  return null;
}

/// The client tokens of api.cyclocity.fr carry a zlib stream (first byte
/// 0x78, the jjwt convention, measured on two captured tokens); RFC 7516
/// specifies raw DEFLATE. Both are accepted.
List<int> _inflate(List<int> data) {
  if (data.isNotEmpty && data[0] == 0x78) {
    try {
      return ZLibDecoder().convert(data);
    } catch (_) {
      // A raw stream may start with the same byte: try it as raw below.
    }
  }
  return ZLibDecoder(raw: true).convert(data);
}
