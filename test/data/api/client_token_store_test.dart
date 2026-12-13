import 'dart:convert';
import 'dart:io';

import 'package:biclou/core/error/failure.dart';
import 'package:biclou/data/api/api_config.dart';
import 'package:biclou/data/api/client_token_store.dart';
import 'package:clock/clock.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_http.dart';

String _b64(List<int> bytes) => base64Url.encode(bytes).replaceAll('=', '');

/// A client token shaped like the real ones: header `{alg, zip: DEF}`, a
/// compressed payload with the claims `sub`, `aud`, `exp`, `ver`, `prm`
/// (values made up). The real tokens are zlib-wrapped (first bytes 78 9c,
/// the jjwt convention); RFC 7516 says raw DEFLATE.
String _clientJwt(
  DateTime exp, {
  String id = 'a',
  bool rawDeflate = false,
  bool compressed = true,
}) {
  final header = {'alg': 'HS512', if (compressed) 'zip': 'DEF'};
  final claims = utf8.encode(
    jsonEncode({
      'sub': 'vls.android.toulouse:PRD',
      'aud': 'cyclocity',
      'exp': exp.millisecondsSinceEpoch ~/ 1000,
      'ver': 1,
      'prm': id,
    }),
  );
  final payload = !compressed
      ? claims
      : rawDeflate
      ? ZLibEncoder(raw: true).convert(claims)
      : ZLibEncoder().convert(claims);
  return '${_b64(utf8.encode(jsonEncode(header)))}.${_b64(payload)}.c2lnbmF0dXJl';
}

const _createPath = 'POST /auth/environments/PRD/client_tokens';
const _renewPath = 'POST /auth/access_tokens';

DioException _offline(Recorded r) => DioException(
  requestOptions: r.options,
  type: DioExceptionType.connectionError,
  error: const SocketException('Network is unreachable'),
);

final class _Harness {
  _Harness(Responder respond, {this.stored}) {
    adapter = FakeAdapter(respond);
    store = ClientTokenStore(
      dio: Dio()..httpClientAdapter = adapter,
      load: () async {
        loads++;
        return stored;
      },
      save: (v) async {
        saved.add(v);
        stored = v;
      },
    );
  }

  late final FakeAdapter adapter;
  late final ClientTokenStore store;

  /// What the disk cache holds.
  String? stored;
  int loads = 0;
  final saved = <String?>[];

  List<String> get calls => [for (final r in adapter.requests) '${r.method} ${r.path}'];
}

void main() {
  final t0 = DateTime.utc(2026, 12, 12, 8);

  group('jwtExpiry', () {
    test('reads exp from a zlib-wrapped DEF payload (the real client token format)', () {
      final exp = DateTime.utc(2026, 12, 12, 10);
      final jwt = _clientJwt(exp);
      final payload = base64Url.decode(base64Url.normalize(jwt.split('.')[1]));
      expect(payload.take(2), [0x78, 0x9c], reason: 'same framing as the captured tokens');
      expect(jwtExpiry(jwt)!.isAtSameMomentAs(exp), isTrue);
    });

    test('reads exp from a raw DEFLATE payload (RFC 7516)', () {
      final exp = DateTime.utc(2026, 12, 12, 10);
      expect(jwtExpiry(_clientJwt(exp, rawDeflate: true))!.isAtSameMomentAs(exp), isTrue);
    });

    test('reads exp from an uncompressed payload', () {
      final exp = DateTime.utc(2026, 12, 12, 10);
      expect(jwtExpiry(_clientJwt(exp, compressed: false))!.isAtSameMomentAs(exp), isTrue);
    });

    test('answers null for an opaque string, a bad payload or no exp', () {
      expect(jwtExpiry('opaque-token'), isNull);
      expect(jwtExpiry('a.b.c'), isNull);
      expect(
        jwtExpiry('${_b64(utf8.encode('{"alg":"HS256"}'))}.${_b64(utf8.encode('{"sub":"x"}'))}.s'),
        isNull,
      );
      expect(
        jwtExpiry(
          '${_b64(utf8.encode('{"alg":"HS256","zip":"DEF"}'))}.${_b64(utf8.encode('{"exp":1}'))}.s',
        ),
        isNull,
      );
    });
  });

  group('ClientTokenStore', () {
    test('creates a token with the public client code and key, then saves it', () async {
      final access = _clientJwt(t0.add(const Duration(hours: 2)));
      final h = _Harness(
        routes({
          _createPath: (_) => FakeResponse.json({'accessToken': access, 'refreshToken': 'r1'}),
        }),
      );

      final token = await withClock(Clock.fixed(t0), h.store.token);

      expect(token, access);
      expect(h.calls, [_createPath]);
      expect(h.adapter.last.json, {'code': ApiConfig.clientCode, 'key': ApiConfig.clientKey});
      expect(h.adapter.last.header('content-type'), startsWith('application/json'));
      expect(h.adapter.last.header('authorization'), isNull);
      expect(jsonDecode(h.saved.single!), {'accessToken': access, 'refreshToken': 'r1'});
    });

    test('concurrent calls share one request', () async {
      final access = _clientJwt(t0.add(const Duration(hours: 2)));
      final h = _Harness(
        routes({
          _createPath: (_) => FakeResponse.json({'accessToken': access, 'refreshToken': 'r1'}),
        }),
      );
      final tokens = await withClock(
        Clock.fixed(t0),
        () => Future.wait([h.store.token(), h.store.token(), h.store.token()]),
      );
      expect(tokens, [access, access, access]);
      expect(h.calls, [_createPath]);
      expect(h.loads, 1);
    });

    test('a fresh token is served from memory', () async {
      final access = _clientJwt(t0.add(const Duration(hours: 2)));
      final h = _Harness(
        routes({
          _createPath: (_) => FakeResponse.json({'accessToken': access, 'refreshToken': 'r1'}),
        }),
      );
      await withClock(Clock.fixed(t0), () async {
        await h.store.token();
        await h.store.token();
      });
      expect(h.calls, [_createPath]);
    });

    test(
      'renews with the refresh token 10 minutes before exp, keeping the refresh token',
      () async {
        var now = t0;
        final first = _clientJwt(t0.add(const Duration(hours: 2)), id: 'first');
        final second = _clientJwt(t0.add(const Duration(hours: 4)), id: 'second');
        final h = _Harness(
          routes({
            _createPath: (_) => FakeResponse.json({'accessToken': first, 'refreshToken': 'r1'}),
            _renewPath: (_) => FakeResponse.json({'accessToken': second}),
          }),
        );
        await withClock(Clock(() => now), () async {
          expect(await h.store.token(), first);
          now = t0.add(const Duration(hours: 1, minutes: 49));
          expect(await h.store.token(), first);
          now = t0.add(const Duration(hours: 1, minutes: 51));
          expect(await h.store.token(), second);
        });
        expect(h.calls, [_createPath, _renewPath]);
        expect(h.adapter.last.json, {'refreshToken': 'r1'});
        expect(jsonDecode(h.saved.last!), {'accessToken': second, 'refreshToken': 'r1'});
      },
    );

    test('a refused renewal falls back on a new token', () async {
      var now = t0;
      final first = _clientJwt(t0.add(const Duration(hours: 2)), id: 'first');
      final fresh = _clientJwt(t0.add(const Duration(hours: 5)), id: 'fresh');
      var created = 0;
      final h = _Harness(
        routes({
          _createPath: (_) => FakeResponse.json({
            'accessToken': created++ == 0 ? first : fresh,
            'refreshToken': 'r$created',
          }),
          _renewPath: (_) => FakeResponse.error(401, 'auth.error.token.expiredRefreshToken'),
        }),
      );
      await withClock(Clock(() => now), () async {
        await h.store.token();
        now = t0.add(const Duration(hours: 3));
        expect(await h.store.token(), fresh);
      });
      expect(h.calls, [_createPath, _renewPath, _createPath]);
    });

    test('a renewal that fails on the network does not request a new token', () async {
      var now = t0;
      final first = _clientJwt(t0.add(const Duration(hours: 2)));
      final h = _Harness(
        routes({
          _createPath: (_) => FakeResponse.json({'accessToken': first, 'refreshToken': 'r1'}),
          _renewPath: (r) => throw _offline(r),
        }),
      );
      await withClock(Clock(() => now), () async {
        await h.store.token();
        now = t0.add(const Duration(hours: 3));
        await expectLater(
          h.store.token(),
          throwsA(isA<AppFailure>().having((f) => f.kind, 'kind', FailureKind.offline)),
        );
      });
      expect(h.calls, [_createPath, _renewPath]);
    });

    test('after a failure the next call tries again', () async {
      var fail = true;
      final access = _clientJwt(t0.add(const Duration(hours: 2)));
      final h = _Harness(
        routes({
          _createPath: (r) {
            if (fail) throw _offline(r);
            return FakeResponse.json({'accessToken': access, 'refreshToken': 'r1'});
          },
        }),
      );
      await withClock(Clock.fixed(t0), () async {
        await expectLater(h.store.token(), throwsA(isA<AppFailure>()));
        fail = false;
        expect(await h.store.token(), access);
      });
    });

    test('invalidate forces a renewal (after a 401)', () async {
      final first = _clientJwt(t0.add(const Duration(hours: 2)), id: 'first');
      final second = _clientJwt(t0.add(const Duration(hours: 2)), id: 'second');
      final h = _Harness(
        routes({
          _createPath: (_) => FakeResponse.json({'accessToken': first, 'refreshToken': 'r1'}),
          _renewPath: (_) => FakeResponse.json({'accessToken': second}),
        }),
      );
      await withClock(Clock.fixed(t0), () async {
        await h.store.token();
        h.store.invalidate();
        expect(await h.store.token(), second);
      });
      expect(h.calls, [_createPath, _renewPath]);
    });

    test('a token without exp lives two hours (minus the margin)', () async {
      var now = t0;
      final h = _Harness(
        routes({
          _createPath: (_) => FakeResponse.json({'accessToken': 'opaque-1', 'refreshToken': 'r1'}),
          _renewPath: (_) => FakeResponse.json({'accessToken': 'opaque-2'}),
        }),
      );
      await withClock(Clock(() => now), () async {
        expect(await h.store.token(), 'opaque-1');
        now = t0.add(const Duration(hours: 1, minutes: 49));
        expect(await h.store.token(), 'opaque-1');
        now = t0.add(const Duration(hours: 1, minutes: 51));
        expect(await h.store.token(), 'opaque-2');
      });
    });

    group('disk cache', () {
      test('a fresh cached token is used without any request', () async {
        final cached = _clientJwt(t0.add(const Duration(hours: 1)));
        final h = _Harness(
          routes({}),
          stored: jsonEncode({'accessToken': cached, 'refreshToken': 'r0'}),
        );
        expect(await withClock(Clock.fixed(t0), h.store.token), cached);
        expect(h.calls, isEmpty);
      });

      test('a stale cached token is renewed with its refresh token', () async {
        final stale = _clientJwt(t0.subtract(const Duration(hours: 1)));
        final renewed = _clientJwt(t0.add(const Duration(hours: 2)));
        final h = _Harness(
          routes({
            _renewPath: (_) => FakeResponse.json({'accessToken': renewed}),
          }),
          stored: jsonEncode({'accessToken': stale, 'refreshToken': 'r0'}),
        );
        expect(await withClock(Clock.fixed(t0), h.store.token), renewed);
        expect(h.calls, [_renewPath]);
        expect(h.adapter.last.json, {'refreshToken': 'r0'});
      });

      test('an unreadable cache is ignored', () async {
        final access = _clientJwt(t0.add(const Duration(hours: 2)));
        final h = _Harness(
          routes({
            _createPath: (_) => FakeResponse.json({'accessToken': access, 'refreshToken': 'r1'}),
          }),
          stored: '{not json',
        );
        expect(await withClock(Clock.fixed(t0), h.store.token), access);
        expect(h.calls, [_createPath]);
      });

      test('the cache is read once', () async {
        var now = t0;
        final h = _Harness(
          routes({
            _createPath: (_) => FakeResponse.json({'accessToken': 'opaque', 'refreshToken': 'r1'}),
            _renewPath: (_) => FakeResponse.json({'accessToken': 'opaque-2'}),
          }),
        );
        await withClock(Clock(() => now), () async {
          await h.store.token();
          now = t0.add(const Duration(hours: 3));
          await h.store.token();
        });
        expect(h.loads, 1);
      });
    });

    group('refusals', () {
      Future<AppFailure> failure(FakeResponse response) async {
        final h = _Harness(routes({_createPath: (_) => response}));
        try {
          await withClock(Clock.fixed(t0), h.store.token);
        } on AppFailure catch (f) {
          return f;
        }
        fail('no failure');
      }

      test('a 5xx is serviceDown', () async {
        final f = await failure(FakeResponse.error(503, 'x'));
        expect(f.kind, FailureKind.serviceDown);
        expect(f.status, 503);
      });

      test('a 4xx is forbidden, with the Bloot-Error-Code', () async {
        final f = await failure(FakeResponse.error(403, 'role.not.allowed'));
        expect(f.kind, FailureKind.forbidden);
        expect(f.code, 'role.not.allowed');
        expect(f.operation, 'client token create');
      });

      test('a 200 without accessToken is badResponse', () async {
        expect(
          (await failure(FakeResponse.json({'refreshToken': 'r'}))).kind,
          FailureKind.badResponse,
        );
      });

      test('a 200 HTML page (Wi-Fi portal) is an AppFailure, not a FormatException', () async {
        final f = await failure(FakeResponse.html('<html><body>Login to the Wi-Fi</body></html>'));
        expect(f.kind, FailureKind.badResponse);
      });

      test('no network is offline', () async {
        final h = _Harness((r) => throw _offline(r));
        await expectLater(
          withClock(Clock.fixed(t0), h.store.token),
          throwsA(isA<AppFailure>().having((f) => f.kind, 'kind', FailureKind.offline)),
        );
      });

      test('a bad certificate is an insecure network, as on any other route', () async {
        final h = _Harness(
          (r) =>
              throw DioException(requestOptions: r.options, type: DioExceptionType.badCertificate),
        );
        await expectLater(
          withClock(Clock.fixed(t0), h.store.token),
          throwsA(isA<AppFailure>().having((f) => f.kind, 'kind', FailureKind.insecureNetwork)),
        );
      });

      test('a refused connection means the service is down', () async {
        final h = _Harness(
          (r) => throw DioException(
            requestOptions: r.options,
            type: DioExceptionType.connectionError,
            error: const SocketException('Connection refused'),
          ),
        );
        await expectLater(
          withClock(Clock.fixed(t0), h.store.token),
          throwsA(isA<AppFailure>().having((f) => f.kind, 'kind', FailureKind.serviceDown)),
        );
      });
    });
  });
}
