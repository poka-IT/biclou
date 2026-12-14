import 'dart:async';
import 'dart:convert';

import 'package:biclou/data/api/failure_classifier.dart';
import 'package:biclou/data/http/url_loading.dart';
import 'package:biclou/platform/url_session.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

/// A session that answers with [respond] and records what it was asked.
/// The URLSession behind the adapter on iOS is verified on the simulator.
final class _FakeSession extends http.BaseClient {
  _FakeSession(this.idle, this.respond);

  final Duration? idle;
  final Future<http.StreamedResponse> Function(http.BaseRequest request) respond;
  final requests = <http.BaseRequest>[];
  final bodies = <String>[];
  bool closed = false;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (closed) throw http.ClientException('closed', request.url);
    requests.add(request);
    bodies.add(utf8.decode(await request.finalize().toBytes()));
    return respond(request);
  }

  @override
  void close() => closed = true;
}

http.StreamedResponse _ok(
  http.BaseRequest request, {
  String body = '{}',
  Map<String, String> headers = const {},
  int status = 200,
}) => http.StreamedResponse(
  Stream.value(utf8.encode(body)),
  status,
  request: request,
  headers: {'content-type': 'application/json', ...headers},
);

void main() {
  late List<_FakeSession> sessions;
  late Future<http.StreamedResponse> Function(http.BaseRequest request) respond;
  late Dio dio;

  /// A Dio as the app's services make them, over the adapter.
  Dio newDio({
    Duration connect = const Duration(seconds: 8),
    Duration receive = const Duration(seconds: 12),
  }) =>
      Dio(
          BaseOptions(
            baseUrl: 'https://api.example.org',
            connectTimeout: connect,
            receiveTimeout: receive,
            sendTimeout: receive,
            responseType: ResponseType.plain,
            validateStatus: (_) => true,
            headers: {'User-Agent': 'Biclou/test (iOS 27.2)'},
          ),
        )
        ..httpClientAdapter = UrlSessionAdapter(
          newSession: (idle) {
            final s = _FakeSession(idle, (r) => respond(r));
            sessions.add(s);
            return s;
          },
        );

  setUp(() {
    sessions = [];
    respond = (r) async => _ok(r);
    dio = newDio();
  });

  test('reads share one session per idle timeout, the longest timeout of the request', () async {
    await dio.get<String>('/a');
    await dio.get<String>('/b');
    expect(sessions, hasLength(1));
    expect(sessions.single.idle, const Duration(seconds: 12));
    expect(sessions.single.requests.map((r) => r.url.path), ['/a', '/b']);
    expect(sessions.single.closed, isFalse);

    await dio.get<String>('/c', options: Options(receiveTimeout: const Duration(seconds: 30)));
    expect(sessions.map((s) => s.idle), [const Duration(seconds: 12), const Duration(seconds: 30)]);
  });

  test('a request without a persistent connection gets a session of its own, closed once the '
      'answer is read', () async {
    final body = StreamController<List<int>>();
    respond = (r) async => http.StreamedResponse(body.stream, 200, request: r);
    final done = dio.post<String>(
      '/unlock',
      data: '{"bike":1}',
      options: Options(contentType: 'application/json', persistentConnection: false),
    );
    await pumpEventQueue();
    expect(sessions, hasLength(1));
    expect(sessions.single.closed, isFalse, reason: 'the answer is still arriving');
    body.add(utf8.encode('{"ok":true}'));
    await body.close();
    expect((await done).data, '{"ok":true}');
    await pumpEventQueue();
    expect(sessions.single.closed, isTrue);

    respond = (r) async => _ok(r);
    await dio.delete<String>('/fav', options: Options(persistentConnection: false));
    expect(sessions, hasLength(2), reason: 'a new session per request');
    expect(sessions.last.closed, isTrue);
  });

  test('a body is sent whole with its headers; no body is no Content-Length', () async {
    await dio.post<String>(
      '/w',
      data: '{"a":1}',
      options: Options(contentType: 'application/json'),
    );
    final post = sessions.single.requests.single;
    expect(post, isA<http.Request>());
    expect(post.contentLength, 7);
    expect(sessions.single.bodies.single, '{"a":1}');
    expect(post.headers['User-Agent'], 'Biclou/test (iOS 27.2)');
    expect(post.headers['content-type'], 'application/json');
    expect(post.headers.keys.map((k) => k.toLowerCase()), isNot(contains('content-length')));

    await dio.get<String>('/r');
    final get = sessions.single.requests.last;
    expect(get, isA<http.StreamedRequest>());
    expect(get.contentLength, isNull);
    expect(sessions.single.bodies.last, isEmpty);
  });

  test('redirects are followed for GET and HEAD only, as dart:io', () async {
    await dio.get<String>('/r');
    await dio.post<String>(
      '/w',
      data: '{}',
      options: Options(contentType: 'application/json'),
    );
    await dio.get<String>('/r', options: Options(followRedirects: false));
    expect(sessions.single.requests.map((r) => r.followRedirects), [true, false, false]);
  });

  test('the Set-Cookie lines URLSession joined are split back', () async {
    respond = (r) async => _ok(
      r,
      headers: {
        'set-cookie':
            'A=1; Path=/; HttpOnly, KC_RESTART=; Expires=Thu, 01-Jan-1970 00:00:10 GMT; Max-Age=0',
      },
    );
    final res = await dio.get<String>('/login');
    expect(res.headers['set-cookie'], [
      'A=1; Path=/; HttpOnly',
      'KC_RESTART=; Expires=Thu, 01-Jan-1970 00:00:10 GMT; Max-Age=0',
    ]);
  });

  test('an answer slower than connect + receive is a timeout that may have been sent, and the '
      'session is released once the task ends', () async {
    final aborted = Completer<void>();
    respond = (r) {
      final answer = Completer<http.StreamedResponse>();
      (r as http.Abortable).abortTrigger!.then((_) {
        aborted.complete();
        answer.completeError(http.RequestAbortedException(r.url));
      });
      return answer.future;
    };
    final sw = Stopwatch()..start();
    final e =
        await newDio(
              connect: const Duration(milliseconds: 40),
              receive: const Duration(milliseconds: 60),
            )
            .post<String>(
              '/unlock',
              data: '{}',
              options: Options(contentType: 'application/json', persistentConnection: false),
            )
            .then<Object?>((_) => null, onError: (Object e) => e);
    expect(sw.elapsedMilliseconds, greaterThanOrEqualTo(160), reason: '40 + 60 + 60 ms');
    expect(e, isA<DioException>());
    final t = classifyTransport(e! as DioException);
    expect(t.kind.name, 'timeout');
    expect(t.maybeSent, isTrue);
    expect(t.retryable, isFalse);
    expect(((e as DioException).error! as UrlLoadingError).code, UrlLoadingError.timedOut);
    await aborted.future;
    await pumpEventQueue();
    expect(sessions.single.closed, isTrue);
  });

  test('a cancel aborts the request', () async {
    final aborted = Completer<void>();
    respond = (r) {
      final answer = Completer<http.StreamedResponse>();
      (r as http.Abortable).abortTrigger!.then((_) {
        aborted.complete();
        answer.completeError(http.RequestAbortedException(r.url));
      });
      return answer.future;
    };
    final token = CancelToken();
    final failure = dio
        .get<String>('/slow', cancelToken: token)
        .then<Object?>((_) => null, onError: (Object e) => e);
    await pumpEventQueue();
    token.cancel();
    final e = await failure;
    expect((e! as DioException).type, DioExceptionType.cancel);
    await aborted.future;
  });

  test('a closed adapter refuses, and closes its shared sessions', () async {
    await dio.get<String>('/a');
    dio.close();
    expect(sessions.single.closed, isTrue);
    await expectLater(dio.get<String>('/b'), throwsA(isA<DioException>()));
  });
}
