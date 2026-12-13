import 'package:biclou/core/error/error_codes.dart';
import 'package:biclou/core/error/failure.dart';
import 'package:biclou/core/log/redact.dart';
import 'package:flutter_test/flutter_test.dart';

final _refPattern = RegExp(r'^[23456789ABCDEFGHJKLMNPQRSTUVWXYZ]{6}$');

void main() {
  group('newRef', () {
    test('six characters of the unambiguous alphabet', () {
      for (var i = 0; i < 500; i++) {
        expect(newRef(), matches(_refPattern));
      }
    });

    test('varies from one call to the next', () {
      final refs = {for (var i = 0; i < 200; i++) newRef()};
      expect(refs.length, greaterThan(195));
    });
  });

  group('AppFailure', () {
    test('gets a reference of its own unless one is given', () {
      expect(AppFailure(FailureKind.offline).ref, matches(_refPattern));
      expect(AppFailure(FailureKind.offline, ref: 'ABC234').ref, 'ABC234');
    });

    test('isNetwork covers the network kinds only', () {
      expect(FailureKind.values.where((k) => AppFailure(k).isNetwork).toSet(), {
        FailureKind.offline,
        FailureKind.connectionLost,
        FailureKind.timeout,
        FailureKind.insecureNetwork,
        FailureKind.captivePortal,
      });
    });

    test('isRetryable covers the transient kinds only', () {
      expect(FailureKind.values.where((k) => AppFailure(k).isRetryable).toSet(), {
        FailureKind.offline,
        FailureKind.connectionLost,
        FailureKind.timeout,
        FailureKind.captivePortal,
        FailureKind.serviceDown,
        FailureKind.rateLimited,
        FailureKind.badResponse,
      });
    });

    test('apiError looks the code up in the catalogue', () {
      final f = AppFailure(
        FailureKind.business,
        code: 'trips.exception.invalid.customer.maxBikesRented',
      );
      expect(f.apiError, ApiError.maxBikesRented);
      expect(AppFailure(FailureKind.business, code: 'never.seen').apiError, isNull);
      expect(AppFailure(FailureKind.business).apiError, isNull);
    });

    test('toLog carries what is set and omits what is not', () {
      final f = AppFailure(
        FailureKind.business,
        code: 'kiwi.exception.no.release.bike',
        status: 409,
        serverMessage: 'no bike',
        operation: 'unlock',
        cause: StateError('boom'),
        ref: 'K7M2QX',
      );
      expect(f.toLog(), {
        'kind': 'business',
        'ref': 'K7M2QX',
        'errorCode': 'kiwi.exception.no.release.bike',
        'status': 409,
        'serverMessage': 'no bike',
        'op': 'unlock',
        'cause': 'StateError: Bad state: boom',
      });
      expect(AppFailure(FailureKind.offline, ref: 'K7M2QX').toLog(), {
        'kind': 'offline',
        'ref': 'K7M2QX',
      });
    });

    test('the error code survives the redaction of the log', () {
      // `code` is masked as a secret (login code, OAuth code): the failure
      // must not log its error code under that key.
      final f = AppFailure(FailureKind.timeout, code: 'transport.timeout', ref: 'K7M2QX');
      expect(redactMap(f.toLog())['errorCode'], 'transport.timeout');
    });

    test('copyWith keeps the reference and the cause', () {
      final cause = Exception('x');
      final f = AppFailure(FailureKind.timeout, code: 'c', cause: cause);
      final g = f.copyWith(kind: FailureKind.uncertain, operation: 'POST /trips');
      expect(g.kind, FailureKind.uncertain);
      expect(g.operation, 'POST /trips');
      expect(g.ref, f.ref);
      expect(g.code, 'c');
      expect(g.cause, same(cause));
    });

    test('toString names the kind, the code and the reference', () {
      final s = AppFailure(
        FailureKind.notFound,
        code: 'x.y',
        status: 404,
        ref: 'K7M2QX',
      ).toString();
      expect(s, contains('notFound'));
      expect(s, contains('x.y'));
      expect(s, contains('404'));
      expect(s, contains('K7M2QX'));
    });
  });

  group('AppFailure.from', () {
    test('wraps anything else as unexpected, with the cause, stack and operation', () {
      final error = StateError('boom');
      final stack = StackTrace.current;
      final f = AppFailure.from(error, stack, 'load stations');
      expect(f.kind, FailureKind.unexpected);
      expect(f.cause, same(error));
      expect(f.stack, same(stack));
      expect(f.operation, 'load stations');
      expect(f.ref, matches(_refPattern));
    });

    test('wraps a thrown string or format error too', () {
      expect(AppFailure.from('oops').kind, FailureKind.unexpected);
      expect(AppFailure.from(const FormatException('bad')).cause, isA<FormatException>());
    });

    test('returns an AppFailure as it is when there is no operation to add', () {
      final f = AppFailure(FailureKind.offline);
      expect(AppFailure.from(f), same(f));
      final withOp = AppFailure(FailureKind.offline, operation: 'first');
      expect(AppFailure.from(withOp, null, 'second'), same(withOp));
    });

    test('adds the operation to an AppFailure that has none, keeping its reference', () {
      final f = AppFailure(FailureKind.serviceDown, status: 503);
      final g = AppFailure.from(f, null, 'GET /stations');
      expect(g, isNot(same(f)));
      expect(g.operation, 'GET /stations');
      expect(g.ref, f.ref);
      expect(g.kind, FailureKind.serviceDown);
      expect(g.status, 503);
    });
  });
}
