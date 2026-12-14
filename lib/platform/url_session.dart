import 'dart:async';
import 'dart:typed_data';

import 'package:cupertino_http/cupertino_http.dart';
import 'package:dio/dio.dart';
import 'package:http/http.dart' as http;
import 'package:objective_c/objective_c.dart' show NSError$Methods, NSStringToString;

import '../core/error/failure.dart';
import '../core/log/log.dart';
import '../data/api/failure_classifier.dart';
import '../data/http/url_loading.dart';

// The iOS transport: every HTTPS request of the app goes through URLSession,
// so that the app uses the operating system's encryption only (docs/api.md
// §4.5, docs/publication.md §5.2). dart:io's TLS is BoringSSL, embedded in
// the Flutter engine.
//
// Every session is ephemeral and keeps nothing, as dart:io: no cookie
// stored or sent by the system (the Keycloak login keeps its own), no URL
// cache, no credential store on disk. The rules that do not depend on
// URLSession are pure functions of lib/data/http/url_loading.dart.

/// A session as dart:io would behave: nothing kept, no waiting for a
/// network, [idle] as URLSession's single timer (60 s when null).
URLSessionConfiguration _configuration(Duration? idle) {
  final c = URLSessionConfiguration.ephemeralSessionConfiguration()
    ..httpShouldSetCookies = false
    ..httpCookieAcceptPolicy = NSHTTPCookieAcceptPolicy.NSHTTPCookieAcceptPolicyNever
    ..cache = null
    ..requestCachePolicy = NSURLRequestCachePolicy.NSURLRequestReloadIgnoringLocalCacheData
    ..waitsForConnectivity = false;
  if (idle != null) c.timeoutIntervalForRequest = idle;
  return c;
}

/// The package:http client of the map tiles and the news pictures: one
/// URLSession, kept for the app's lifetime.
http.Client urlSessionClient() {
  log.i('http', 'URLSession opened', {'for': 'package:http'});
  return CupertinoClient.fromSessionConfiguration(_configuration(null));
}

/// Dio over URLSession, with what the app relies on from Dio over dart:io:
///
/// - timeouts: URLSession's idle timer set to the longest of the request's
///   timeouts ([urlSessionIdleTimeout]), and the answer's header awaited at
///   most connect + send + receive ([answerDeadline]); Dio itself watches
///   the receive timeout between chunks of the body;
/// - `persistentConnection: false` (writes, Keycloak) runs the request on a
///   session of its own, invalidated after the answer: a new connection,
///   never one left by an earlier request (docs/api.md §4.3);
/// - redirects followed for GET and HEAD only ([followsRedirects]);
/// - a [CancelToken] cancels the URLSession task;
/// - a failure is a [DioException] carrying a [UrlLoadingError], which
///   `classifyTransport` reads (docs/api.md §4.4);
/// - `Set-Cookie` lines split back ([headerValues]).
///
/// URLSession adds what the request lacks: `Accept: */*`,
/// `Accept-Language` from the system languages, `Accept-Encoding`, and
/// `Content-Type: application/x-www-form-urlencoded` on a POST with a body
/// and no type (measured, macOS 27.2, 2026-12-14). Every request of the
/// app with a body names its type.
class UrlSessionAdapter implements HttpClientAdapter {
  /// [newSession] opens a session with an idle timeout; a URLSession by
  /// default, a fake in tests.
  UrlSessionAdapter({http.Client Function(Duration? idle)? newSession})
    : _newSession = newSession ?? _urlSession;

  static http.Client _urlSession(Duration? idle) =>
      CupertinoClient.fromSessionConfiguration(_configuration(idle));

  final http.Client Function(Duration? idle) _newSession;
  final _shared = <Duration?, _Session>{};
  bool _closed = false;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (_closed) throw StateError("Can't establish connection after the adapter was closed.");
    final hasBody = requestStream != null;
    final idle = urlSessionIdleTimeout(
      connect: options.connectTimeout,
      send: options.sendTimeout,
      receive: options.receiveTimeout,
      hasBody: hasBody,
    );
    final deadline = answerDeadline(
      connect: options.connectTimeout,
      send: options.sendTimeout,
      receive: options.receiveTimeout,
      hasBody: hasBody,
    );
    final abort = Completer<void>();
    void abortNow() {
      if (!abort.isCompleted) abort.complete();
    }

    unawaited(cancelFuture?.whenComplete(abortNow));
    final request = await _request(options, requestStream, abort.future);

    final shared = options.persistentConnection;
    final session = shared
        ? _shared.putIfAbsent(idle, () => _Session(_newSession(idle), idle, shared: true))
        : _Session(_newSession(idle), idle, shared: false);
    session.begin();
    // A session of its own serves this request only.
    if (!shared) session.closeWhenIdle();
    final sent = session.client.send(request);
    final http.StreamedResponse response;
    try {
      response = deadline == null ? await sent : await sent.timeout(deadline);
    } on TimeoutException {
      abortNow();
      // The task ends with the abort; the session is released then.
      unawaited(
        sent
            .then((r) => r.stream.listen(null).cancel(), onError: (Object _) {})
            .whenComplete(session.end),
      );
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.receiveTimeout,
        error: UrlLoadingError(
          UrlLoadingError.urlDomain,
          UrlLoadingError.timedOut,
          'no answer header within ${deadline!.inMilliseconds} ms',
        ),
      );
    } catch (e, st) {
      session.end();
      throw _dioException(options, e, st);
    }

    final url = switch (response) {
      http.BaseResponseWithUrl(:final url) => url,
      _ => options.uri,
    };
    final redirected = url != options.uri;
    final (stream, discard) = _body(response.stream, options, session.end);
    return ResponseBody(
      stream,
      response.statusCode,
      statusMessage: response.reasonPhrase,
      isRedirect: response.isRedirect || redirected,
      // URLSession does not tell the status of the redirects it followed.
      redirects: [if (redirected) RedirectRecord(0, options.method, url)],
      headers: {for (final h in response.headers.entries) h.key: headerValues(h.key, h.value)},
      // Dio closes an answer it will not read: the task is cancelled.
      onClose: discard,
    );
  }

  /// The package:http request of [options]. A body is sent whole, with its
  /// length (the app's bodies are small JSON, forms and photos). Without
  /// one, no `Content-Length` on a GET, as dart:io.
  static Future<http.BaseRequest> _request(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void> abort,
  ) async {
    final http.BaseRequest request;
    if (requestStream != null) {
      final bytes = BytesBuilder(copy: false);
      await requestStream.forEach(bytes.add);
      request = http.AbortableRequest(options.method, options.uri, abortTrigger: abort)
        ..bodyBytes = bytes.takeBytes();
    } else {
      final streamed = http.AbortableStreamedRequest(
        options.method,
        options.uri,
        abortTrigger: abort,
      );
      unawaited(streamed.sink.close());
      request = streamed;
    }
    options.headers.forEach((name, value) {
      if (value == null || name.toLowerCase() == 'content-length') return;
      request.headers[name] = value is Iterable ? value.join(', ') : '$value';
    });
    return request
      ..followRedirects = followsRedirects(options.method, requested: options.followRedirects)
      ..maxRedirects = options.maxRedirects
      ..persistentConnection = options.persistentConnection;
  }

  /// The body as Dio wants it, failures translated, [done] called once the
  /// task is over (all read, failed or cancelled); and how to drop it
  /// unread.
  static (Stream<Uint8List>, void Function()) _body(
    Stream<List<int>> source,
    RequestOptions options,
    void Function() done,
  ) {
    var ended = false;
    void end() {
      if (ended) return;
      ended = true;
      done();
    }

    StreamSubscription<List<int>>? sub;
    late final StreamController<Uint8List> out;
    out = StreamController<Uint8List>(
      onListen: () {
        sub = source.listen(
          (chunk) => out.add(chunk is Uint8List ? chunk : Uint8List.fromList(chunk)),
          onError: (Object e, StackTrace st) => out.addError(_dioException(options, e, st), st),
          onDone: () {
            end();
            unawaited(out.close());
          },
        );
      },
      onPause: () => sub?.pause(),
      onResume: () => sub?.resume(),
      onCancel: () async {
        await sub?.cancel();
        end();
      },
    );
    void discard() {
      if (!out.hasListener && sub == null) unawaited(out.stream.listen(null).cancel());
    }

    return (out.stream, discard);
  }

  /// [e] as Dio reports a transport failure.
  static DioException _dioException(RequestOptions options, Object e, StackTrace st) {
    if (e is DioException) return e;
    if (e is NSErrorClientException) {
      final error = UrlLoadingError(e.error.domain.toDartString(), e.error.code, e.message);
      return DioException(
        requestOptions: options,
        type: switch (classifyUrlLoadingError(error).kind) {
          FailureKind.timeout => DioExceptionType.receiveTimeout,
          FailureKind.cancelled => DioExceptionType.cancel,
          _ => DioExceptionType.connectionError,
        },
        error: error,
        stackTrace: st,
      );
    }
    if (e is http.RequestAbortedException) {
      return DioException.requestCancelled(requestOptions: options, reason: e);
    }
    return DioException(
      requestOptions: options,
      type: DioExceptionType.unknown,
      error: e,
      stackTrace: st,
    );
  }

  @override
  void close({bool force = false}) {
    _closed = true;
    for (final s in _shared.values) {
      s.closeWhenIdle();
    }
    _shared.clear();
  }
}

/// A URLSession and the requests running on it: invalidated once asked to
/// close and idle (closing it with a task running throws).
final class _Session {
  _Session(this.client, Duration? idle, {required bool shared}) {
    final data = {'idleS': idle?.inSeconds, 'shared': shared};
    // One shared session per adapter and timeout, a handful per run; one
    // per write and per Keycloak request.
    if (shared) {
      log.i('http', 'URLSession opened', data);
    } else {
      log.d('http', 'URLSession opened', data);
    }
  }

  final http.Client client;
  int _running = 0;
  bool _closing = false;
  bool _closed = false;

  void begin() => _running++;

  void end() {
    _running--;
    _closeIfIdle();
  }

  void closeWhenIdle() {
    _closing = true;
    _closeIfIdle();
  }

  void _closeIfIdle() {
    if (!_closing || _closed || _running > 0) return;
    _closed = true;
    try {
      client.close();
    } on StateError catch (e) {
      log.w('http', 'URLSession left open', error: e);
    }
  }
}
