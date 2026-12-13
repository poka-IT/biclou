import 'dart:io';
import 'dart:typed_data';

import 'package:biclou/core/error/failure.dart';
import 'package:biclou/data/api/api_client.dart';
import 'package:biclou/data/api/client_token_store.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_http.dart';

/// Identity whose renewals are counted. Toulouse answers `identity-<n>`,
/// another city `<city>-identity-<n>`.
final class _Identity implements IdentitySource {
  int forced = 0;
  final asked = <String>[];
  final renewed = <String>[];
  AppFailure? refuseRenewal;

  @override
  Future<String> accessToken(String contract, {bool forceRefresh = false}) async {
    asked.add(contract);
    if (forceRefresh) {
      forced++;
      renewed.add(contract);
      if (refuseRenewal != null) throw refuseRenewal!;
    }
    return contract == 'toulouse' ? 'identity-$forced' : '$contract-identity-$forced';
  }
}

/// An account route of Toulouse.
const _acc = '/contracts/toulouse/accounts/acc-1';

final class _Harness {
  _Harness(Responder respond) : api = FakeAdapter(respond) {
    tokens = FakeAdapter((_) {
      issued++;
      return FakeResponse.json({'accessToken': 'client-$issued', 'refreshToken': 'r$issued'});
    });
    client = ApiClient(
      userAgent: 'Biclou/test (Dart)',
      clientTokens: ClientTokenStore(
        dio: Dio()..httpClientAdapter = tokens,
        load: () async => null,
        save: (_) async {},
      ),
      identity: identity,
      dio: Dio()..httpClientAdapter = api,
      sleep: (d) async => sleeps.add(d),
    );
  }

  final FakeAdapter api;
  late final FakeAdapter tokens;
  late final ApiClient client;
  final identity = _Identity();
  final sleeps = <Duration>[];
  int issued = 0;
}

TypeMatcher<AppFailure> _failure(FailureKind kind, {String? code}) => isA<AppFailure>()
    .having((f) => f.kind, 'kind', kind)
    .having((f) => f.code, 'code', code ?? anything);

DioException _socket(String message) => DioException(
  requestOptions: RequestOptions(),
  type: DioExceptionType.connectionError,
  error: SocketException(message),
);

void main() {
  group('read', () {
    test('sends the client token, the version, the user agent; parses JSON', () async {
      final h = _Harness((_) => FakeResponse.json({'n': 1}));
      final n = await h.client.read(
        '/contracts/toulouse/stations',
        accept: 'application/vnd.station.v4+json',
        parse: (j) => (j! as Map)['n'],
      );
      expect(n, 1);
      final r = h.api.last;
      expect(r.method, 'GET');
      expect(r.header('Authorization'), 'Taknv1 client-1');
      expect(r.header('Accept'), 'application/vnd.station.v4+json');
      expect(r.header('User-Agent'), 'Biclou/test (Dart)');
      expect(r.header('Identity'), isNull);
    });

    test('sends no Content-Type: /bikes and rewards/configurations answer 415 to one', () async {
      final h = _Harness((_) => FakeResponse.json([]));
      await h.client.read(
        '/contracts/toulouse/bikes',
        query: {'stationNumber': 1},
        accept: 'application/vnd.bikes.v4+json',
        parse: (_) => null,
      );
      expect(h.api.last.header('content-type'), isNull);
    });

    test('adds the identity on account routes, nothing on public ones', () async {
      final h = _Harness((_) => FakeResponse.json(null));
      await h.client.read(_acc, auth: Auth.account, parse: (_) => null);
      expect(h.api.last.header('Identity'), 'identity-0');
      await h.client.read('/b', auth: Auth.none, parse: (_) => null);
      expect(h.api.last.header('Authorization'), isNull);
      expect(h.api.last.header('Identity'), isNull);
      expect(h.issued, 1, reason: 'the public read asked for no token');
    });

    test("each account read carries its own city's identity", () async {
      final h = _Harness((_) => FakeResponse.json(null));
      await h.client.read('/contracts/lyon/accounts/acc-9', auth: Auth.account, parse: (_) => null);
      expect(h.api.last.header('Identity'), 'lyon-identity-0');
      await h.client.read(_acc, auth: Auth.account, parse: (_) => null);
      expect(h.api.last.header('Identity'), 'identity-0');
      expect(h.identity.asked, ['lyon', 'toulouse']);
    });

    test('a 401 renews the identity of that city only', () async {
      var n = 0;
      final h = _Harness((_) => ++n == 1 ? const FakeResponse(401, '') : FakeResponse.json(1));
      await h.client.read('/contracts/lyon/accounts/acc-9/x', auth: Auth.account, parse: (j) => j);
      expect(h.identity.renewed, ['lyon']);
      expect(h.api.last.header('Identity'), 'lyon-identity-1');
    });

    test('an account read without a city in its path fails without being sent', () async {
      final h = _Harness((_) => FakeResponse.json(null));
      await expectLater(
        h.client.read('/accounts/acc-1', auth: Auth.account, parse: (_) => null),
        throwsA(_failure(FailureKind.unexpected, code: 'identity.noContract')),
      );
      expect(h.api.requests, isEmpty);
      expect(h.identity.asked, isEmpty);
    });

    test('repeats list query parameters', () async {
      final h = _Harness((_) => FakeResponse.json([]));
      await h.client.read(
        '/q',
        query: {
          'status': ['A', 'B'],
          'page': 0,
        },
        parse: (_) => null,
      );
      expect(h.api.last.query, {
        'status': ['A', 'B'],
        'page': ['0'],
      });
    });

    test('retries gateway errors with backoff, then succeeds', () async {
      var n = 0;
      final h = _Harness((_) => ++n < 3 ? const FakeResponse(503, '') : FakeResponse.json('ok'));
      expect(await h.client.read('/x', parse: (j) => j), 'ok');
      expect(h.api.requests, hasLength(3));
      expect(h.sleeps, [const Duration(milliseconds: 400), const Duration(milliseconds: 1200)]);
    });

    test('gives up after three attempts: the servers are down', () async {
      final h = _Harness(
        (_) => const FakeResponse(502, '<html>Bad gateway</html>', contentType: 'text/html'),
      );
      await expectLater(
        h.client.read('/x', parse: (j) => j),
        throwsA(_failure(FailureKind.serviceDown)),
      );
      expect(h.api.requests, hasLength(3));
    });

    test('retries a reset or refused connection, not a DNS failure', () async {
      var n = 0;
      final h = _Harness(
        (_) => ++n == 1 ? throw _socket('Connection reset by peer') : FakeResponse.json(1),
      );
      expect(await h.client.read('/x', parse: (j) => j), 1);

      final dns = _Harness((_) => throw _socket("Failed host lookup: 'api.cyclocity.fr'"));
      await expectLater(
        dns.client.read('/x', parse: (j) => j),
        throwsA(_failure(FailureKind.offline, code: 'socket.offline')),
      );
      expect(dns.api.requests, hasLength(1));
    });

    test('a 401 renews the client token once and replays', () async {
      var n = 0;
      final h = _Harness((_) => ++n == 1 ? const FakeResponse(401, '') : FakeResponse.json(1));
      expect(await h.client.read('/x', parse: (j) => j), 1);
      expect(h.issued, 2);
      expect(h.api.requests.map((r) => r.header('Authorization')), [
        'Taknv1 client-1',
        'Taknv1 client-2',
      ]);
    });

    test('a second 401 is a refusal', () async {
      final h = _Harness((_) => const FakeResponse(401, ''));
      await expectLater(
        h.client.read('/x', parse: (j) => j),
        throwsA(_failure(FailureKind.forbidden)),
      );
      expect(h.api.requests, hasLength(2));
    });

    test('a 401 on an account route renews both the identity and the client token', () async {
      var n = 0;
      final h = _Harness((_) => ++n == 1 ? const FakeResponse(401, '') : FakeResponse.json(1));
      await h.client.read('$_acc/x', auth: Auth.account, parse: (j) => j);
      expect(h.identity.forced, 1);
      expect(h.issued, 2, reason: 'a bare 401 means a missing Taknv1 (docs/api.md §3.2)');
      expect(h.api.last.header('Identity'), 'identity-1');
    });

    test('a 403 Tomcat page on an account route renews the identity once', () async {
      var n = 0;
      final h = _Harness(
        (_) => ++n == 1
            ? const FakeResponse(
                403,
                '<html><body>HTTP Status 403</body></html>',
                contentType: 'text/html',
              )
            : FakeResponse.json(1),
      );
      expect(await h.client.read('$_acc/x', auth: Auth.account, parse: (j) => j), 1);
      expect(h.identity.forced, 1);

      final dead = _Harness(
        (_) => const FakeResponse(403, '<html></html>', contentType: 'text/html'),
      );
      await expectLater(
        dead.client.read('$_acc/x', auth: Auth.account, parse: (j) => j),
        throwsA(_failure(FailureKind.sessionExpired)),
      );
      expect(dead.api.requests, hasLength(2));
    });

    test('renewIdentity: false renews only the client token on a 403 page', () async {
      final h = _Harness((_) => const FakeResponse(403, '<html></html>', contentType: 'text/html'));
      await expectLater(
        h.client.read('$_acc/x', auth: Auth.account, renewIdentity: false, parse: (j) => j),
        throwsA(_failure(FailureKind.sessionExpired).having((f) => f.status, 'status', 403)),
      );
      expect(h.identity.forced, 0, reason: 'no refresh, hence no silent login');
      expect(h.issued, 2, reason: 'a fresh client token rules out a stale Taknv1');
      expect(h.api.requests, hasLength(2));
      expect(h.api.requests.map((r) => r.header('Identity')), everyElement('identity-0'));
    });

    test('a timeout is not retried', () async {
      final h = _Harness(
        (_) => throw DioException(
          requestOptions: RequestOptions(),
          type: DioExceptionType.receiveTimeout,
        ),
      );
      await expectLater(
        h.client.read('/x', parse: (j) => j),
        throwsA(_failure(FailureKind.timeout)),
      );
      expect(h.api.requests, hasLength(1));
    });

    test('an HTML page on a 200 is a captive portal', () async {
      final h = _Harness(
        (_) =>
            const FakeResponse(200, '<!DOCTYPE html><title>Wifi</title>', contentType: 'text/html'),
      );
      await expectLater(
        h.client.read('/x', parse: (j) => j),
        throwsA(_failure(FailureKind.captivePortal)),
      );
    });

    test('an unreadable body is a bad response', () async {
      final h = _Harness((_) => const FakeResponse(200, '{"truncated'));
      await expectLater(
        h.client.read('/x', parse: (j) => j),
        throwsA(_failure(FailureKind.badResponse)),
      );
      final p = _Harness((_) => FakeResponse.json({'a': 1}));
      await expectLater(
        p.client.read('/x', parse: (j) => (j! as Map)['missing'] as String),
        throwsA(_failure(FailureKind.badResponse)),
      );
    });

    test('a coded refusal keeps the code and the server message', () async {
      final h = _Harness(
        (_) =>
            FakeResponse.error(400, 'trips.exception.invalid.customer.maxBikesRented', 'Too many'),
      );
      await expectLater(
        h.client.read('/x', parse: (j) => j),
        throwsA(
          _failure(FailureKind.business, code: 'trips.exception.invalid.customer.maxBikesRented')
              .having((f) => f.serverMessage, 'serverMessage', 'Too many')
              .having((f) => f.status, 'status', 400)
              .having((f) => f.operation, 'operation', 'GET /x'),
        ),
      );
    });

    test('the operation label names the failure', () async {
      final h = _Harness((_) => const FakeResponse(404, ''));
      await expectLater(
        h.client.read('/x', parse: (j) => j, op: 'station'),
        throwsA(isA<AppFailure>().having((f) => f.operation, 'operation', 'station')),
      );
    });
  });

  group('readText', () {
    test('returns the body, HTML included', () async {
      final h = _Harness((_) => const FakeResponse(200, '<rss/>', contentType: 'text/html'));
      expect(await h.client.readText('/news', op: 'news'), '<rss/>');
    });
  });

  group('readBytes', () {
    test('returns the raw bytes with the requested types', () async {
      final pdf = [0x25, 0x50, 0x44, 0x46, 0xff, 0x00];
      final h = _Harness((_) => FakeResponse.bytes(pdf, contentType: 'application/pdf'));
      final bytes = await h.client.readBytes(
        '$_acc/bill',
        accept: 'application/pdf',
        contentType: 'application/vnd.transaction.v1+json',
        auth: Auth.account,
        op: 'bill',
      );
      expect(bytes, isA<Uint8List>());
      expect(bytes, pdf);
      expect(h.api.last.header('Accept'), 'application/pdf');
    });

    test('classifies errors like a read', () async {
      final h = _Harness((_) => FakeResponse.error(404, 'document.not.found'));
      await expectLater(h.client.readBytes('$_acc/bill', op: 'bill'), throwsA(isA<AppFailure>()));
    });
  });

  group('write', () {
    test('sends the JSON body and the account identity; parses the answer', () async {
      final h = _Harness((_) => FakeResponse.json({'id': 'b1'}));
      final r = await h.client.write(
        'POST',
        '$_acc/bookings',
        body: {'stationNumber': 3},
        contentType: 'application/vnd.trip.v6+json',
        parse: (j) => (j! as Map)['id'],
      );
      expect(r, isA<WriteOk<Object?>>().having((ok) => ok.value, 'value', 'b1'));
      expect(h.api.last.json, {'stationNumber': 3});
      expect(h.api.last.header('Identity'), 'identity-0');
      expect(h.api.last.header('content-type'), contains('vnd.trip.v6'));
    });

    test('a write without a body names no Content-Type, as the Android app', () async {
      // application/json on a bodiless write: 500 on the bookmark routes
      // (2026-12-13); the Android app sends none (DC §7.8).
      final h = _Harness((_) => FakeResponse.json(null));
      await h.client.write('POST', '$_acc/rewards/consume/promocode');
      expect(h.api.last.header('content-type'), isNull);
    });

    test(
      'a body without a named type goes out as JSON; a named type is kept, body or not',
      () async {
        final h = _Harness((_) => FakeResponse.json(null));
        await h.client.write('POST', '$_acc/faqs', body: {'a': 1});
        expect(h.api.last.header('content-type'), contains('application/json'));
        await h.client.write(
          'DELETE',
          '$_acc/stationbookmarks/1',
          contentType: 'application/vnd.account.v4+json',
        );
        expect(h.api.last.header('content-type'), 'application/vnd.account.v4+json');
      },
    );

    test('passes query parameters', () async {
      final h = _Harness((_) => FakeResponse.json(null));
      await h.client.write(
        'POST',
        '$_acc/processes',
        query: {
          'returns': ['A', 'B'],
        },
      );
      expect(h.api.last.query, {
        'returns': ['A', 'B'],
      });
    });

    test('is never retried on a server error, whose outcome is unknown', () async {
      final h = _Harness((_) => const FakeResponse(503, ''));
      final r = await h.client.write('POST', '$_acc/unlock');
      expect(r, isA<WriteFailed<Object?>>().having((f) => f.certain, 'certain', isFalse));
      expect(h.api.requests, hasLength(1));
      expect(h.sleeps, isEmpty);
    });

    test('a coded server error leaves the outcome unknown', () async {
      final h = _Harness((_) => FakeResponse.error(500, 'trips.exception.release'));
      final r = await h.client.write('POST', '$_acc/unlock');
      expect(
        r,
        isA<WriteFailed<Object?>>()
            .having((f) => f.certain, 'certain', isFalse)
            .having((f) => f.failure.code, 'code', 'trips.exception.release'),
      );
    });

    test('a bare 400 or a redirect leaves the outcome unknown', () async {
      final bare = _Harness((_) => const FakeResponse(400, ''));
      expect(
        await bare.client.write('POST', '$_acc/x'),
        isA<WriteFailed<Object?>>().having((f) => f.certain, 'certain', isFalse),
      );
      final moved = _Harness(
        (_) => const FakeResponse(302, '', headers: {'location': 'http://portal/'}),
      );
      expect(
        await moved.client.write('POST', '$_acc/x'),
        isA<WriteFailed<Object?>>().having((f) => f.certain, 'certain', isFalse),
      );
    });

    test('each write opens its own transport, reads share one', () async {
      var made = 0;
      final shared = FakeAdapter((_) => FakeResponse.json(null));
      final writes = FakeAdapter((_) => FakeResponse.json(null));
      final client = ApiClient(
        userAgent: 'test',
        clientTokens: ClientTokenStore(
          dio: Dio()
            ..httpClientAdapter = FakeAdapter((_) => FakeResponse.json({'accessToken': 'c'})),
          load: () async => null,
          save: (_) async {},
        ),
        identity: _Identity(),
        dio: Dio()..httpClientAdapter = shared,
        writeTransport: () {
          made++;
          return Dio()..httpClientAdapter = writes;
        },
      );
      await client.read('/a', parse: (_) => null);
      await client.write('POST', '$_acc/b');
      await client.write('POST', '$_acc/c');
      expect(made, 2);
      expect(shared.requests.map((r) => r.path), ['/a']);
      expect(writes.requests.map((r) => r.path), ['$_acc/b', '$_acc/c']);
      expect(
        writes.last.header('User-Agent'),
        'test',
        reason: 'a fresh transport gets the same base options',
      );
    });

    test('a coded refusal certainly did not apply', () async {
      final h = _Harness(
        (_) => FakeResponse.error(400, 'trips.exception.invalid.customer.maxBikesRented'),
      );
      final r = await h.client.write('POST', '$_acc/unlock');
      expect(
        r,
        isA<WriteFailed<Object?>>()
            .having((f) => f.certain, 'certain', isTrue)
            .having((f) => f.failure.kind, 'kind', FailureKind.business),
      );
    });

    test('an HTML page or an unreadable answer leaves the outcome unknown', () async {
      final html = _Harness(
        (_) => const FakeResponse(200, '<html></html>', contentType: 'text/html'),
      );
      final a = await html.client.write('POST', '$_acc/x');
      expect(a, isA<WriteFailed<Object?>>().having((f) => f.certain, 'certain', isFalse));

      final bad = _Harness((_) => const FakeResponse(200, '{"cut'));
      final b = await bad.client.write('POST', '$_acc/x', parse: (j) => j);
      expect(b, isA<WriteFailed<Object?>>().having((f) => f.certain, 'certain', isFalse));
    });

    test('no network before sending is certain, a timeout after sending is not', () async {
      final dns = _Harness((_) => throw _socket('Failed host lookup'));
      final a = await dns.client.write('POST', '$_acc/x');
      expect(a, isA<WriteFailed<Object?>>().having((f) => f.certain, 'certain', isTrue));

      final slow = _Harness(
        (_) => throw DioException(
          requestOptions: RequestOptions(),
          type: DioExceptionType.receiveTimeout,
        ),
      );
      final b = await slow.client.write('POST', '$_acc/x');
      expect(
        b,
        isA<WriteFailed<Object?>>()
            .having((f) => f.certain, 'certain', isFalse)
            .having((f) => f.failure.kind, 'kind', FailureKind.timeout),
      );
      expect(slow.api.requests, hasLength(1));
    });

    test('a 401 on a non-idempotent write renews but does not replay', () async {
      final h = _Harness((_) => const FakeResponse(401, ''));
      final r = await h.client.write('POST', '$_acc/unlock');
      expect(h.api.requests, hasLength(1));
      expect(h.identity.forced, 1, reason: 'the next call goes out with fresh credentials');
      expect(
        r,
        isA<WriteFailed<Object?>>()
            .having((f) => f.certain, 'certain', isFalse)
            .having((f) => f.failure.kind, 'kind', FailureKind.uncertain)
            .having((f) => f.failure.code, 'code', 'http.401.write'),
      );
    });

    test('a 401 on an idempotent write renews and replays once', () async {
      var n = 0;
      final h = _Harness((_) => ++n == 1 ? const FakeResponse(401, '') : FakeResponse.json(true));
      final r = await h.client.write('PUT', '$_acc/bookmarks/3', idempotent: true, parse: (j) => j);
      expect(r, isA<WriteOk<Object?>>());
      expect(h.api.requests, hasLength(2));
    });

    test(
      'an expired session on renewal is reported, outcome unknown for a non-idempotent write',
      () async {
        final h = _Harness((_) => const FakeResponse(401, ''));
        h.identity.refuseRenewal = AppFailure(
          FailureKind.sessionExpired,
          code: 'session.refreshExpired',
        );
        final r = await h.client.write('POST', '$_acc/unlock');
        expect(
          r,
          isA<WriteFailed<Object?>>()
              .having((f) => f.certain, 'certain', isFalse)
              .having((f) => f.failure.kind, 'kind', FailureKind.sessionExpired),
        );
      },
    );

    test('a write carries the identity of the city in its path', () async {
      final h = _Harness((_) => FakeResponse.json(null));
      await h.client.write('POST', '/contracts/lyon/accounts/acc-9/bookings');
      expect(h.api.last.header('Identity'), 'lyon-identity-0');
      expect(h.identity.asked, ['lyon']);
    });

    test('an account write without a city in its path is not sent, certainly', () async {
      final h = _Harness((_) => FakeResponse.json(null));
      final r = await h.client.write('POST', '/unlock');
      expect(h.api.requests, isEmpty);
      expect(h.identity.asked, isEmpty);
      expect(
        r,
        isA<WriteFailed<Object?>>()
            .having((f) => f.certain, 'certain', isTrue)
            .having((f) => f.failure.code, 'code', 'identity.noContract'),
      );
    });

    test('valueOrThrow returns the value or throws the failure', () async {
      expect(const WriteOk(3).valueOrThrow, 3);
      final f = AppFailure(FailureKind.business);
      expect(() => WriteFailed<int>(f, certain: true).valueOrThrow, throwsA(same(f)));
    });
  });

  group('contractOfPath', () {
    test('reads the segment after /contracts/', () {
      expect(contractOfPath('/contracts/toulouse/accounts/acc-1/trips'), 'toulouse');
      expect(contractOfPath('/contracts/lyon'), 'lyon');
      expect(contractOfPath('/contracts/nantes/offers/3/packages?x=1'), 'nantes');
      expect(contractOfPath('https://api.cyclocity.fr/contracts/dublin/accounts/a'), 'dublin');
      expect(contractOfPath('/contracts/caf%C3%A9/accounts/a'), 'café');
    });

    test('null when the path names no city', () {
      expect(contractOfPath('/contracts'), isNull);
      expect(contractOfPath('/contracts/'), isNull);
      expect(contractOfPath('/auth/access_tokens'), isNull);
      expect(contractOfPath('/accounts/contracts/toulouse'), isNull);
      expect(contractOfPath(''), isNull);
    });
  });
}
