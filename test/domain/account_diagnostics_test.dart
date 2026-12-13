import 'package:biclou/core/log/log.dart';
import 'package:biclou/domain/account_diagnostics.dart';
import 'package:flutter_test/flutter_test.dart';

LogEntry _e(
  int n,
  String msg, {
  String tag = 'http',
  LogLevel level = LogLevel.info,
  String? ref,
  String? err,
}) => LogEntry(
  time: DateTime.utc(2026, 12, 12, 10, 0, n),
  seq: n,
  level: level,
  tag: tag,
  msg: msg,
  ref: ref,
  error: err,
);

void main() {
  group('recentLog', () {
    final entries = [for (var i = 1; i <= 300; i++) _e(i, 'line $i')];

    test('the last 200 lines, newest first', () {
      final out = recentLog(entries);
      expect(out.length, 200);
      expect(out.first.seq, 300);
      expect(out.last.seq, 101);
    });

    test('a reference finds its lines anywhere in memory', () {
      final withRef = [
        ...entries.take(5),
        _e(6, 'failure', ref: '7HE3ZX', level: LogLevel.warn),
        ...entries.skip(6),
      ];
      final out = recentLog(withRef, query: '7he3zx');
      expect([for (final e in out) e.seq], [6]);
    });

    test('text is searched in tag, message and error, case ignored', () {
      final list = [
        _e(1, 'GET /stations -> 200'),
        _e(2, 'start', tag: 'app'),
        _e(3, 'x', err: 'SocketException'),
      ];
      expect([for (final e in recentLog(list, query: 'stations')) e.seq], [1]);
      expect([for (final e in recentLog(list, query: 'APP')) e.seq], [2]);
      expect([for (final e in recentLog(list, query: 'socket')) e.seq], [3]);
    });
  });

  group('looksLikeRef', () {
    test('six letters or digits', () {
      expect(looksLikeRef('7HE3ZX'), isTrue);
      expect(looksLikeRef(' 7he3zx '), isTrue);
      expect(looksLikeRef('7HE3Z'), isFalse);
      expect(looksLikeRef('7HE 3Z'), isFalse);
    });
  });

  group('crashSummary', () {
    test('reads the fatal entry of last_crash.json', () {
      final s = crashSummary({
        'session': 'ABC123',
        'entry': {
          't': '2026-12-11T18:02:00.000Z',
          'l': 'fatal',
          'tag': 'flutter',
          'msg': 'uncaught',
          'err': 'StateError: Bad state',
          'ref': 'Q2W3E4',
        },
        'recent': [{}, {}, {}],
      })!;
      expect(s.time, DateTime.utc(2026, 12, 11, 18, 2));
      expect(s.tag, 'flutter');
      expect(s.message, 'uncaught');
      expect(s.error, 'StateError: Bad state');
      expect(s.session, 'ABC123');
      expect(s.ref, 'Q2W3E4');
      expect(s.recentLines, 3);
    });

    test('null without a report or without its entry', () {
      expect(crashSummary(null), isNull);
      expect(crashSummary({'session': 'x'}), isNull);
    });
  });

  group('diagnosticHeader', () {
    test('version, device, city, session state and log session, no account data', () {
      final h = diagnosticHeader(
        appVersion: '1.2.0',
        buildNumber: '42',
        device: {'os': 'android', 'model': 'Pixel 8'},
        city: 'toulouse',
        logSession: 'S3SS10',
        signedIn: true,
        accountContract: 'toulouse',
        previousCrash: true,
        now: DateTime.utc(2026, 12, 12, 9),
      );
      expect(h, {
        'app': 'Biclou',
        'version': '1.2.0',
        'build': '42',
        'device': {'os': 'android', 'model': 'Pixel 8'},
        'city': 'toulouse',
        'logSession': 'S3SS10',
        'signedIn': true,
        'accountContract': 'toulouse',
        'previousCrash': true,
        'exportedAt': '2026-12-12T09:00:00.000Z',
      });
    });

    test('signed out: no account contract', () {
      final h = diagnosticHeader(
        appVersion: '1',
        buildNumber: '1',
        device: const {},
        city: null,
        logSession: 'S',
        signedIn: false,
        now: DateTime.utc(2026),
      );
      expect(h.containsKey('accountContract'), isFalse);
      expect(h['city'], isNull);
      expect(h.containsKey('signedInCities'), isFalse);
    });

    test('names every signed-in city, sorted, and nothing more about them', () {
      final h = diagnosticHeader(
        appVersion: '1',
        buildNumber: '1',
        device: const {},
        city: 'nantes',
        logSession: 'S',
        signedIn: false,
        signedInCities: const ['toulouse', 'lyon'],
        now: DateTime.utc(2026),
      );
      expect(h['signedInCities'], ['lyon', 'toulouse']);
      expect(h['signedIn'], isFalse, reason: 'the city on screen has no session');
    });
  });
}
