import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:biclou/data/api/api_client.dart';
import 'package:biclou/data/api/client_token_store.dart';
import 'package:dio/dio.dart';

/// Raw text of `test/fixtures/<path>`.
String readFixture(String path) => File('test/fixtures/$path').readAsStringSync();

/// Decoded JSON of `test/fixtures/<path>`.
Object? readFixtureJson(String path) => jsonDecode(readFixture(path));

/// A [Responder] that dispatches on `"METHOD /path"`: a [String] key must
/// match exactly, a [RegExp] key must match the whole line. Anything else
/// gets a 404 with the code `test.noRoute`, so a missing route fails loudly.
Responder routes(Map<Pattern, Responder> table) => (r) {
  final line = '${r.method} ${r.path}';
  for (final e in table.entries) {
    final key = e.key;
    final hit = key is String ? key == line : key.matchAsPrefix(line)?.end == line.length;
    if (hit) return e.value(r);
  }
  return FakeResponse.error(404, 'test.noRoute', line);
};

/// A request the fake server received.
final class Recorded {
  Recorded(this.options, this.body);

  final RequestOptions options;
  final Uint8List? body;

  String get method => options.method;
  String get path => options.uri.path;
  Map<String, List<String>> get query => options.uri.queryParametersAll;

  String? header(String name) {
    for (final e in options.headers.entries) {
      if (e.key.toLowerCase() == name.toLowerCase()) return '${e.value}';
    }
    if (name.toLowerCase() == 'content-type') return options.contentType;
    return null;
  }

  String get text => body == null ? '' : utf8.decode(body!, allowMalformed: true);

  Object? get json => body == null || body!.isEmpty ? null : jsonDecode(text);

  /// Fields of an `application/x-www-form-urlencoded` body.
  Map<String, String> get form => text.isEmpty ? const {} : Uri.splitQueryString(text);
}

/// A canned answer.
final class FakeResponse {
  const FakeResponse(
    this.status,
    this.body, {
    this.contentType = 'application/json',
    this.headers = const {},
    this.bytes,
    this.cookies = const [],
  });

  /// An HTML page, optionally setting cookies.
  factory FakeResponse.html(String body, {int status = 200, List<String> cookies = const []}) =>
      FakeResponse(status, body, contentType: 'text/html;charset=utf-8', cookies: cookies);

  /// A redirect to [location], optionally setting cookies.
  factory FakeResponse.redirect(
    String location, {
    int status = 302,
    List<String> cookies = const [],
  }) => FakeResponse(
    status,
    '',
    contentType: 'text/html;charset=utf-8',
    headers: {'location': location},
    cookies: cookies,
  );

  /// A binary answer (PDF bills).
  factory FakeResponse.bytes(
    List<int> bytes, {
    int status = 200,
    String contentType = 'application/octet-stream',
  }) => FakeResponse(status, '', contentType: contentType, bytes: bytes);

  factory FakeResponse.json(Object? json, {int status = 200}) =>
      FakeResponse(status, json == null ? '' : jsonEncode(json));

  /// The API's error format, doubled by `Bloot-Error-Code` (docs/api.md §3.2).
  factory FakeResponse.error(int status, String code, [String message = 'refused']) => FakeResponse(
    status,
    jsonEncode({'code': code, 'message': message}),
    headers: {'bloot-error-code': code},
  );

  final int status;
  final String body;
  final String contentType;
  final Map<String, String> headers;

  /// When set, sent instead of [body].
  final List<int>? bytes;

  /// Raw `Set-Cookie` values, one header line each.
  final List<String> cookies;
}

typedef Responder = FakeResponse Function(Recorded request);

/// Answers every request with [respond] and records it.
final class FakeAdapter implements HttpClientAdapter {
  FakeAdapter(this.respond);

  final Responder respond;
  final requests = <Recorded>[];

  /// How many times the owner closed it.
  int closes = 0;

  Recorded get last => requests.last;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    Uint8List? body;
    if (requestStream != null) {
      final b = BytesBuilder();
      await for (final chunk in requestStream) {
        b.add(chunk);
      }
      body = b.takeBytes();
    }
    final rec = Recorded(options, body);
    requests.add(rec);
    final r = respond(rec);
    final headers = {
      'content-type': [r.contentType],
      for (final h in r.headers.entries) h.key: [h.value],
      if (r.cookies.isNotEmpty) 'set-cookie': r.cookies,
    };
    final bytes = r.bytes;
    return bytes != null
        ? ResponseBody.fromBytes(bytes, r.status, headers: headers)
        : ResponseBody.fromString(r.body, r.status, headers: headers);
  }

  @override
  void close({bool force = false}) => closes++;
}

final class _Identity implements IdentitySource {
  @override
  Future<String> accessToken(String contract, {bool forceRefresh = false}) async =>
      'identity-token';
}

/// An [ApiClient] whose API traffic goes to [adapter]; the client token
/// comes from a second fake that always grants one.
ApiClient fakeClient(FakeAdapter adapter) {
  final tokenDio = Dio()
    ..httpClientAdapter = FakeAdapter(
      (_) => FakeResponse.json({'accessToken': 'client-token', 'refreshToken': 'refresh'}),
    );
  final tokens = ClientTokenStore(dio: tokenDio, load: () async => null, save: (_) async {});
  return ApiClient(
    userAgent: 'biclou-test',
    clientTokens: tokens,
    identity: _Identity(),
    dio: Dio()..httpClientAdapter = adapter,
  );
}
