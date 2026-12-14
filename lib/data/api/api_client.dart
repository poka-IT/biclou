import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../core/error/failure.dart';
import '../../core/log/log.dart';
import '../../core/log/redact.dart';
import 'api_config.dart';
import 'client_token_store.dart';
import 'failure_classifier.dart';
import 'rate_limiter.dart';
import 'routes.dart';

export 'routes.dart' show Auth, ApiRoute, RouteCall, Routes, BodyKind, Scan;

/// Supplies the Keycloak access token of the user's session in a city.
abstract interface class IdentitySource {
  /// A valid access token of the session of [contract], renewed if it
  /// expires soon or if [forceRefresh]. Throws an [AppFailure] of kind
  /// [FailureKind.sessionExpired] when that city has no session or it
  /// cannot be renewed.
  Future<String> accessToken(String contract, {bool forceRefresh = false});
}

/// The contract a route belongs to: the segment after a leading
/// `/contracts/`, decoded. Null for any other path. An account request
/// takes its identity from this city and no other (docs/api.md §2.4).
String? contractOfPath(String path) {
  final Uri uri;
  try {
    uri = Uri.parse(path);
  } on FormatException {
    return null;
  }
  final segments = uri.pathSegments;
  if (segments.length < 2 || segments[0] != 'contracts' || segments[1].isEmpty) return null;
  return segments[1];
}

/// Outcome of a write. A write is never retried automatically: either it is
/// known to have succeeded, known to have failed, or its effect is unknown
/// and the caller must settle it by reading the state back.
sealed class WriteResult<T> {
  const WriteResult();

  /// The value, or throws the failure (certain or not).
  T get valueOrThrow => switch (this) {
    WriteOk<T>(:final value) => value,
    WriteFailed<T>(:final failure) => throw failure,
  };
}

final class WriteOk<T> extends WriteResult<T> {
  const WriteOk(this.value);
  final T value;
}

final class WriteFailed<T> extends WriteResult<T> {
  const WriteFailed(this.failure, {required this.certain});
  final AppFailure failure;

  /// True when the server certainly did not apply the write.
  final bool certain;
}

/// Waits between read attempts; replaced in tests.
typedef Sleep = Future<void> Function(Duration);

/// One request as it ended, for the live scan (`live_scan.dart`).
final class Exchange {
  const Exchange(this.route, {this.status, this.errorCode, this.html = false, this.failure});

  final ApiRoute route;

  /// Null when no status arrived.
  final int? status;

  /// `bloot-error-code` header or `code` of the JSON error body.
  final String? errorCode;
  final bool html;

  /// Code of the transport failure when no status arrived.
  final String? failure;
}

/// HTTP access to the Cyclocity API with the platform's rules built in:
/// versioned media types, client token and identity headers, rate limits,
/// bounded retries for reads only, outcome classification for writes, and a
/// log line for every exchange (docs/api.md §2.4, §4, docs/diagnostics.md).
///
/// The classification itself lives in `failure_classifier.dart`, as pure
/// functions.
class ApiClient {
  /// [dio] carries the reads. [writeTransport] makes the transport of each
  /// write; by default a new [Dio], hence a new `HttpClient` and a new
  /// connection, closed after the answer (docs/api.md §4.3: a keep-alive
  /// connection reused by a write loses POSTs). When only [dio] is given
  /// (tests), writes share it.
  ///
  /// [adapter] makes the adapter of every [Dio] this client creates: one
  /// for the reads, one per write (URLSession on iOS, dart:io elsewhere).
  ApiClient({
    required this._userAgent,
    required this.clientTokens,
    required this.identity,
    Dio? dio,
    Dio Function()? writeTransport,
    HttpClientAdapter Function()? adapter,
    Sleep? sleep,
  }) : _dio = dio ?? _newDio(adapter),
       _writeTransport = writeTransport ?? (dio != null ? (() => dio) : (() => _newDio(adapter))),
       _closeWriteTransport = writeTransport == null && dio == null,
       _sleep = sleep ?? Future<void>.delayed {
    _configure(_dio);
  }

  static Dio _newDio(HttpClientAdapter Function()? adapter) =>
      adapter == null ? Dio() : (Dio()..httpClientAdapter = adapter());

  final String _userAgent;
  final Dio _dio;
  final Dio Function() _writeTransport;
  final bool _closeWriteTransport;
  final Sleep _sleep;

  Dio _configure(Dio dio) {
    dio.options
      ..baseUrl = ApiConfig.baseUrl
      ..connectTimeout = ApiConfig.connectTimeout
      ..receiveTimeout = ApiConfig.readTimeout
      ..sendTimeout = ApiConfig.readTimeout
      ..responseType = ResponseType.plain
      ..validateStatus = ((_) => true)
      ..listFormat = ListFormat.multi
      ..headers = {'User-Agent': _userAgent, 'Accept-Language': 'fr-FR'};
    return dio;
  }

  final ClientTokenStore clientTokens;
  final IdentitySource identity;

  /// Told of every request as it ends; the live scan listens here.
  void Function(Exchange exchange)? observer;

  /// When true, a route marked [Scan.never] throws a [StateError] before
  /// anything is sent. The live scan sets it: no bug of the scan can
  /// unlock a bike or spend points.
  bool refuseIrreversible = false;

  final _bikesLimiter = RateLimiter(max: 9, window: const Duration(seconds: 8));
  final _globalLimiter = RateLimiter(max: 40, window: const Duration(seconds: 10));

  static const _readAttempts = 3;

  /// GET returning the decoded JSON, mapped through [parse]. Gateway errors
  /// and retryable transport errors are retried up to three times; a 401
  /// renews the credentials once.
  ///
  /// With [renewIdentity] false, a refusal renews the client token only and
  /// the identity stays as it is: a second refusal is then the answer. The
  /// read back after an account deletion needs it (docs/api.md §6.6).
  Future<T> read<T>(
    RouteCall call, {
    required T Function(Object? json) parse,
    Map<String, Object?>? query,
    String? op,
    bool renewIdentity = true,
  }) async {
    final req = _Request.read(call, query: query, op: op, renewIdentity: renewIdentity);
    final res = await _readWithRetry(req);
    return _decode(res, req, parse);
  }

  /// GET returning the raw text (RSS, HTML pages). HTML is a valid answer.
  Future<String> readText(RouteCall call, {Map<String, Object?>? query, String? op}) async {
    final req = _Request.read(call, query: query, op: op, allowHtml: true);
    final res = await _readWithRetry(req);
    return res.text;
  }

  /// GET returning the raw bytes (PDF bills).
  Future<Uint8List> readBytes(RouteCall call, {Map<String, Object?>? query, String? op}) async {
    final req = _Request.read(call, query: query, op: op, bytes: true);
    final res = await _readWithRetry(req);
    return res.bytes;
  }

  /// POST, PUT, PATCH or DELETE, sent once, in the shape its route
  /// declares: the route alone names `Accept` and `Content-Type`, and the
  /// [body] must be of the route's [BodyKind] (an [ArgumentError]
  /// otherwise, before anything is sent).
  ///
  /// A 401 renews the credentials. The write is replayed only when its
  /// route is idempotent: a 401 has been seen on a write the server had
  /// already applied (reported by velov-plus), so replaying an unlock or a
  /// purchase could run it twice. Otherwise the outcome is reported as
  /// unknown and the caller reads the state back.
  Future<WriteResult<T>> write<T>(
    RouteCall call, {
    Object? body,
    Map<String, Object?>? query,
    T Function(Object? json)? parse,
    String? op,
  }) async {
    final req = _Request.write(call, body: body, query: query, op: op);
    final idempotent = call.route.idempotent;
    var renewed = false;
    while (true) {
      final transport = _configure(_writeTransport());
      final _Response res;
      try {
        res = await _send(req, renewed ? 2 : 1, transport);
      } on _TransportError catch (t) {
        return WriteFailed(t.failure, certain: !t.maybeSent);
      } on AppFailure catch (f) {
        // Credentials could not be obtained: nothing was sent.
        return WriteFailed(f, certain: true);
      } finally {
        if (_closeWriteTransport) transport.close();
      }
      if (_credentialsRefused(req, res) && !renewed) {
        renewed = true;
        try {
          await _renewAuth(req);
        } on AppFailure catch (f) {
          return WriteFailed(f, certain: idempotent);
        }
        if (idempotent) continue;
        final f = _failure(FailureKind.uncertain, req, res, code: 'http.${res.status}.write');
        log.failure('http', f, '${req.method} ${req.path}: ${res.status} on a write, not replayed');
        return WriteFailed(f, certain: false);
      }
      if (res.ok) {
        if (res.html) {
          final f = _failure(FailureKind.captivePortal, req, res, code: 'html.2xx');
          log.failure('http', f, 'write answered with HTML');
          return WriteFailed(f, certain: false);
        }
        try {
          return WriteOk(_decode(res, req, parse ?? (_) => null as T));
        } on AppFailure catch (f) {
          // Applied, but the answer is unreadable: the caller re-reads.
          return WriteFailed(f, certain: false);
        }
      }
      final f = _statusFailure(req, res);
      return WriteFailed(
        f,
        certain: writeCertainlyFailed(res.status, code: f.code, html: res.html),
      );
    }
  }

  /// A bare 401 (no or stale `Taknv1`, docs/api.md §3.2), or Tomcat's 403
  /// page on an account route (identity missing or expired).
  static bool _credentialsRefused(_Request req, _Response res) =>
      req.auth != Auth.none &&
      (res.status == 401 || (res.status == 403 && res.html && req.auth == Auth.account));

  // ---------------------------------------------------------------------

  Future<_Response> _readWithRetry(_Request req) async {
    var renewed = false;
    for (var attempt = 1; ; attempt++) {
      final _Response res;
      try {
        res = await _send(req, attempt, _dio);
      } on _TransportError catch (t) {
        if (t.retryable && attempt < _readAttempts) {
          await _sleep(_backoff(attempt));
          continue;
        }
        throw t.failure;
      }
      if (shouldRetryStatus(res.status) && attempt < _readAttempts) {
        await _sleep(_backoff(attempt));
        continue;
      }
      if (!renewed && _credentialsRefused(req, res)) {
        renewed = true;
        await _renewAuth(req);
        continue;
      }
      if (res.ok) {
        if (!req.allowHtml && res.html) {
          final f = _failure(FailureKind.captivePortal, req, res, code: 'html.2xx');
          log.failure('http', f, 'read answered with HTML');
          throw f;
        }
        return res;
      }
      throw _statusFailure(req, res);
    }
  }

  static Duration _backoff(int attempt) => Duration(milliseconds: attempt == 1 ? 400 : 1200);

  /// Renews what the refusal may be about. On an account route both tokens
  /// may be at fault: a bare 401 means a missing `Taknv1`. Only the
  /// identity of the request's city is renewed, unless the request keeps it.
  Future<void> _renewAuth(_Request req) async {
    clientTokens.invalidate();
    if (req.auth == Auth.account && req.renewIdentity) {
      await identity.accessToken(_identityContract(req), forceRefresh: true);
    }
  }

  /// The city whose identity an account request carries. A path without
  /// one is a bug: failing here sends nothing, rather than a token of
  /// whichever city happens to be at hand.
  static String _identityContract(_Request req) {
    final contract = req.contract;
    if (contract != null) return contract;
    final f = AppFailure(FailureKind.unexpected, code: 'identity.noContract', operation: req.label);
    log.failure('http', f, '${req.method} ${req.path}: account route without a contract');
    throw f;
  }

  Future<_Response> _send(_Request req, int attempt, Dio dio) async {
    if (refuseIrreversible && req.route.scan == Scan.never) {
      throw StateError('route ${req.route.name} refused: it cannot be undone');
    }
    // Checked before anything leaves, the rate limiter included.
    final contract = req.auth == Auth.account ? _identityContract(req) : null;
    await (req.path.contains('/bikes') ? _bikesLimiter : _globalLimiter).acquire();
    final headers = <String, Object>{'Accept': ?req.accept};
    if (req.auth != Auth.none) {
      headers['Authorization'] = 'Taknv1 ${await clientTokens.token()}';
    }
    if (contract != null) {
      headers['Identity'] = await identity.accessToken(contract);
    }
    final body = req.body;
    final data = body == null || body is FormData || body is String ? body : jsonEncode(body);
    final sw = Stopwatch()..start();
    final options = Options(
      method: req.method,
      headers: headers,
      contentType: req.contentType,
      responseType: req.bytes ? ResponseType.bytes : ResponseType.plain,
      followRedirects: !req.isWrite,
      persistentConnection: !req.isWrite,
      sendTimeout: req.isWrite ? ApiConfig.writeTimeout : null,
      receiveTimeout: req.isWrite ? ApiConfig.writeTimeout : null,
    );
    try {
      // The type argument matters: Dio decodes JSON bodies for any type
      // but String, even with a plain response type (measured on dio 5.11).
      final Response<Object?> raw = req.bytes
          ? await dio.request<List<int>>(
              req.path,
              data: data,
              queryParameters: req.query,
              options: options,
            )
          : await dio.request<String>(
              req.path,
              data: data,
              queryParameters: req.query,
              options: options,
            );
      final res = _Response(raw);
      _logExchange(req, res, sw.elapsedMilliseconds, attempt);
      _observe(req, res);
      return res;
    } on DioException catch (e, st) {
      final t = classifyTransport(e);
      final failure = AppFailure(
        t.kind,
        code: t.code,
        operation: req.label,
        cause: e.error ?? e,
        stack: st,
      );
      log.failure(
        'http',
        failure,
        '${req.method} ${req.path} failed after ${sw.elapsedMilliseconds}ms (attempt $attempt)',
      );
      observer?.call(Exchange(req.route, failure: t.code));
      throw _TransportError(failure, maybeSent: t.maybeSent, retryable: t.retryable);
    }
  }

  void _observe(_Request req, _Response res) {
    final watch = observer;
    if (watch == null) return;
    final error = res.ok
        ? null
        : readErrorBody(
            headerCode: res.header('bloot-error-code'),
            body: req.bytes ? null : res.text,
            html: res.html,
          ).code;
    watch(Exchange(req.route, status: res.status, errorCode: error, html: res.html));
  }

  void _logExchange(_Request req, _Response res, int ms, int attempt) {
    final data = <String, Object?>{
      'status': res.status,
      'ms': ms,
      if (attempt > 1) 'attempt': attempt,
      'op': ?req.op,
      'bytes': res.length,
      'query': ?req.query,
      if (req.isWrite && req.body is! FormData) 'body': req.body,
      'errorCode': ?res.header('bloot-error-code'),
      if (!res.ok && !req.bytes) 'response': clip(res.text, 1500),
      for (final h in const ['x-request-id', 'x-correlation-id', 'x-b3-traceid', 'traceparent'])
        h: ?res.header(h),
    };
    final line = '${req.method} ${req.path} -> ${res.status} ${ms}ms';
    if (res.ok) {
      log.i('http', line, data);
    } else {
      log.w('http', line, data: data);
    }
  }

  T _decode<T>(_Response res, _Request req, T Function(Object? json) parse) {
    final text = res.text;
    try {
      final Object? json = text.isEmpty ? null : jsonDecode(text);
      return parse(json);
    } catch (e, st) {
      final f = AppFailure(
        FailureKind.badResponse,
        status: res.status,
        operation: req.label,
        cause: e,
        stack: st,
      );
      log.e(
        'http',
        'cannot read ${req.method} ${req.path}',
        data: {'ref': f.ref, 'body': clip(text, 1500)},
        error: e,
        stack: st,
      );
      throw f;
    }
  }

  AppFailure _statusFailure(_Request req, _Response res) {
    final html = res.html;
    final error = readErrorBody(
      headerCode: res.header('bloot-error-code'),
      body: req.bytes ? null : res.text,
      html: html,
    );
    final kind = kindForStatus(
      res.status,
      code: error.code,
      html: html,
      withIdentity: req.auth == Auth.account,
    );
    final f = _failure(kind, req, res, code: error.code, message: error.message);
    log.failure('http', f, '${req.method} ${req.path} refused');
    return f;
  }

  AppFailure _failure(
    FailureKind kind,
    _Request req,
    _Response res, {
    String? code,
    String? message,
  }) => AppFailure(
    kind,
    code: code,
    status: res.status,
    serverMessage: message,
    operation: req.label,
  );
}

final class _Request {
  _Request._(
    RouteCall call, {
    required this.isWrite,
    this.query,
    this.body,
    this.op,
    this.allowHtml = false,
    this.bytes = false,
    this.renewIdentity = true,
  }) : route = call.route,
       path = call.path,
       contract = contractOfPath(call.path);

  factory _Request.read(
    RouteCall call, {
    Map<String, Object?>? query,
    String? op,
    bool allowHtml = false,
    bool bytes = false,
    bool renewIdentity = true,
  }) {
    final route = call.route;
    if (!route.isRead || route.body != BodyKind.none) {
      throw ArgumentError('route ${route.name} is not a read');
    }
    return _Request._(
      call,
      isWrite: false,
      query: query,
      op: op,
      allowHtml: allowHtml,
      bytes: bytes,
      renewIdentity: renewIdentity,
    );
  }

  factory _Request.write(RouteCall call, {Object? body, Map<String, Object?>? query, String? op}) {
    final route = call.route;
    if (route.isRead) throw ArgumentError('route ${route.name} is a read');
    final fits = switch (route.body) {
      BodyKind.none || BodyKind.emptyObject => body == null,
      BodyKind.json => body is Map || body is List,
      BodyKind.multipart => body is FormData,
    };
    if (!fits) {
      throw ArgumentError('route ${route.name} takes ${route.body.name}, got ${body.runtimeType}');
    }
    return _Request._(
      call,
      isWrite: true,
      query: query,
      body: route.body == BodyKind.emptyObject ? const <String, Object?>{} : body,
      op: op,
    );
  }

  final ApiRoute route;
  final String path;

  /// The city of the route, from [path].
  final String? contract;
  final Map<String, Object?>? query;
  final Object? body;
  final String? op;
  final bool isWrite;
  final bool allowHtml;
  final bool bytes;

  /// False when a refusal must not refresh the identity ([ApiClient.read]).
  final bool renewIdentity;

  String get method => route.method;
  String? get accept => route.accept;

  /// From the route only. Null on a read unless the route names one (the
  /// bill, docs/api.md §3.1): `/bikes` and `rewards/configurations` answer
  /// 415 to a GET that carries `Content-Type: application/json` (measured
  /// 2026-12-12, `tool/probe/get_content_type.dart`). Null on a multipart
  /// write: the transport writes the type with its boundary.
  String? get contentType => route.contentType;
  Auth get auth => route.auth;

  String get label => op ?? route.name;
}

/// An answer with a status, as text or bytes.
final class _Response {
  _Response(this._raw);

  final Response<Object?> _raw;

  int get status => _raw.statusCode ?? 0;
  bool get ok => status >= 200 && status < 300;
  String? header(String name) => _raw.headers.value(name);

  String get text => switch (_raw.data) {
    final String s => s,
    final List<int> b => utf8.decode(b, allowMalformed: true),
    _ => '',
  };

  Uint8List get bytes => switch (_raw.data) {
    final Uint8List b => b,
    final List<int> b => Uint8List.fromList(b),
    final String s => Uint8List.fromList(utf8.encode(s)),
    _ => Uint8List(0),
  };

  int get length => switch (_raw.data) {
    final String s => s.length,
    final List<int> b => b.length,
    _ => 0,
  };

  bool get html => looksLikeHtml(
    contentType: header(Headers.contentTypeHeader),
    body: _raw.data is String ? _raw.data! as String : null,
  );
}

/// A failure before any HTTP status arrived.
final class _TransportError implements Exception {
  _TransportError(this.failure, {required this.maybeSent, this.retryable = false});
  final AppFailure failure;
  final bool maybeSent;
  final bool retryable;
}
