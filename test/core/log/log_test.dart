import 'dart:convert';
import 'dart:io';

import 'package:biclou/core/error/failure.dart';
import 'package:biclou/core/log/log.dart';
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';

// `log` is the app-wide instance (its constructor is private): every test
// attaches it to a fresh directory and reads back only its own tag.

const _jwt =
    'eyJhbGciOiJSUzI1NiJ9.eyJzdWIiOiJ1c2VyLTEyMyIsImV4cCI6MTc2NTUyODAwMH0.c2lnbmF0dXJlLXZhbHVl';

/// The calendar day of the log file names: local date of the clock.
String _day(DateTime t) => t.toIso8601String().substring(0, 10);

List<File> _logFiles(Directory dir) =>
    dir.listSync().whereType<File>().where((f) => f.path.endsWith('.jsonl')).toList()
      ..sort((a, b) => a.path.compareTo(b.path));

String _name(File f) => f.uri.pathSegments.last;

List<Map<String, Object?>> _read(File f) => [
  for (final l in f.readAsLinesSync())
    if (l.isNotEmpty) (jsonDecode(l) as Map).cast<String, Object?>(),
];

/// Lines of [tag] across every log file of [dir].
List<Map<String, Object?>> _tagged(Directory dir, String tag) => [
  for (final f in _logFiles(dir)) ..._read(f).where((l) => l['tag'] == tag),
];

void _touch(File f, DateTime modified, {int size = 10}) {
  f.writeAsStringSync('x' * size);
  f.setLastModifiedSync(modified);
}

/// A sparse file of [bytes]: counts in the size budget without using disk.
void _sparse(File f, int bytes, DateTime modified) {
  f.openSync(mode: FileMode.write)
    ..truncateSync(bytes)
    ..closeSync();
  f.setLastModifiedSync(modified);
}

void main() {
  late Directory dir;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('biclou_log_test_');
    await log.attach(dir);
  });

  tearDown(() async {
    log
      ..console = null
      ..verbose = false
      ..writeThrough = false;
    await dir.delete(recursive: true);
  });

  group('lines', () {
    test('an error is written at once as one JSON object per line', () {
      log.e(
        'lines1',
        'request failed',
        data: {'status': 503, 'path': '/stations'},
        error: StateError('boom'),
        stack: StackTrace.current,
      );
      final lines = _tagged(dir, 'lines1');
      expect(lines, hasLength(1));
      final l = lines.single;
      expect(l.keys, containsAll(<String>['t', 'n', 'l', 'tag', 'msg', 'data', 'err', 'stack']));
      expect(l['l'], 'error');
      expect(l['msg'], 'request failed');
      expect(l['data'], {'status': 503, 'path': '/stations'});
      expect(l['err'], 'StateError: Bad state: boom');
      expect(l['stack'], isA<String>());
      expect(DateTime.parse(l['t']! as String).isUtc, isTrue);
      expect(l.containsKey('ref'), isFalse);
    });

    test('sequence numbers grow line after line', () {
      log
        ..e('seq', 'a')
        ..e('seq', 'b');
      final n = _tagged(dir, 'seq').map((l) => l['n']! as int).toList();
      expect(n[1], n[0] + 1);
    });

    test('info and warn lines wait for the next error, in order', () {
      log
        ..i('order', 'one', {'k': 1})
        ..w('order', 'two');
      expect(_tagged(dir, 'order'), isEmpty);
      log.e('order', 'three');
      expect(_tagged(dir, 'order').map((l) => l['msg']), ['one', 'two', 'three']);
    });

    test('pending lines are flushed within a second', () async {
      log.i('timer', 'later');
      expect(_tagged(dir, 'timer'), isEmpty);
      await Future<void>.delayed(const Duration(milliseconds: 1300));
      expect(_tagged(dir, 'timer').single['msg'], 'later');
    });

    test('write-through: every kept line reaches the file at once', () {
      log
        ..writeThrough = true
        ..i('through', 'now')
        ..d('through', 'debug stays in memory');
      expect(_tagged(dir, 'through').map((l) => l['msg']), ['now']);
    });

    test('turning write-through on writes the pending lines', () {
      log.i('pending', 'before');
      expect(_tagged(dir, 'pending'), isEmpty);
      log.writeThrough = true;
      expect(_tagged(dir, 'pending').single['msg'], 'before');
    });

    test('debug lines stay in memory unless verbose', () {
      log
        ..d('dbg', 'quiet')
        ..e('dbg', 'flush');
      expect(_tagged(dir, 'dbg').map((l) => l['msg']), ['flush']);
      expect(log.recent.where((e) => e.tag == 'dbg').map((e) => e.msg), ['quiet', 'flush']);

      log
        ..verbose = true
        ..d('dbg2', 'loud')
        ..e('dbg2', 'flush');
      expect(_tagged(dir, 'dbg2').map((l) => l['msg']), ['loud', 'flush']);
    });

    test('console echoes warnings and errors, everything when verbose', () {
      final echoed = <String>[];
      log
        ..console = echoed.add
        ..i('echo', 'info')
        ..w('echo', 'warn')
        ..e('echo', 'error');
      expect(echoed, hasLength(2));
      expect(echoed[0], contains('W/echo warn'));
      expect(echoed[1], contains('E/echo error'));

      echoed.clear();
      log
        ..verbose = true
        ..d('echo', 'debug');
      expect(echoed.single, contains('D/echo debug'));
    });

    test('entries are broadcast as they are added', () async {
      final got = <LogEntry>[];
      final sub = log.entries.listen(got.add);
      log.i('stream', 'hello');
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();
      expect(got.single.msg, 'hello');
    });
  });

  group('failure', () {
    test('an unexpected failure is an error with its reference, data and stack', () {
      final f = AppFailure(
        FailureKind.unexpected,
        cause: StateError('null check'),
        stack: StackTrace.current,
        operation: 'load stations',
        ref: 'K7M2QX',
      );
      log.failure('fail1', f);
      final l = _tagged(dir, 'fail1').single;
      expect(l['l'], 'error');
      expect(l['ref'], 'K7M2QX');
      expect(l['msg'], 'failure unexpected');
      expect((l['data']! as Map)['op'], 'load stations');
      expect(l['err'], 'StateError: Bad state: null check');
      expect(l['stack'], isA<String>());
    });

    test('a network failure is a warning without stack, a cancellation is debug', () {
      log
        ..failure('fail2', AppFailure(FailureKind.offline, stack: StackTrace.current), 'no network')
        ..failure('fail2', AppFailure(FailureKind.cancelled))
        ..e('fail2', 'flush');
      final lines = _tagged(dir, 'fail2');
      expect(lines.map((l) => l['l']), ['warn', 'error']);
      expect(lines.first['msg'], 'no network');
      expect(lines.first.containsKey('stack'), isFalse);
      expect(log.recent.where((e) => e.tag == 'fail2').map((e) => e.level), [
        LogLevel.warn,
        LogLevel.debug,
        LogLevel.error,
      ]);
    });
  });

  group('redaction', () {
    test('message, data and error are redacted before they reach the file', () {
      log.e(
        'secret',
        'id_token $_jwt for jean.dupont@example.org',
        data: {
          'password': 'hunter2',
          'nested': {'refreshToken': 'r-123', 'ok': 1},
        },
        error: Exception('Authorization: Bearer abc.def'),
      );
      final text = _logFiles(dir).map((f) => f.readAsStringSync()).join();
      for (final secret in ['hunter2', 'r-123', 'abc.def', _jwt, 'jean.dupont@']) {
        expect(text, isNot(contains(secret)), reason: secret);
      }
      final l = _tagged(dir, 'secret').single;
      expect(l['msg'], 'id_token <jwt> for j***@example.org');
      expect(l['data'], {
        'password': '<redacted>',
        'nested': {'refreshToken': '<redacted>', 'ok': 1},
      });
      expect(l['err'], '_Exception: Exception: Authorization: Bearer <token>');
    });
  });

  group('memory', () {
    test('keeps the last 2000 entries', () {
      for (var i = 0; i < 2005; i++) {
        log.d('ring', 'n$i');
      }
      final recent = log.recent;
      expect(recent, hasLength(2000));
      expect(recent.first.msg, 'n5');
      expect(recent.last.msg, 'n2004');
    });
  });

  group('crash', () {
    test('fatal writes the entry to the log and last_crash.json at once', () {
      log
        ..i('crash1', 'before')
        ..fatal('crash1', 'uncaught', StateError('boom'), StackTrace.current);
      final crashFile = File('${dir.path}/last_crash.json');
      expect(crashFile.existsSync(), isTrue);
      final crash = (jsonDecode(crashFile.readAsStringSync()) as Map).cast<String, Object?>();
      expect(crash['session'], log.session);
      final entry = (crash['entry']! as Map).cast<String, Object?>();
      expect(entry['l'], 'fatal');
      expect(entry['msg'], 'uncaught');
      expect(entry['err'], 'StateError: Bad state: boom');
      final recent = (crash['recent']! as List).cast<Map<String, Object?>>();
      expect(recent.length, lessThanOrEqualTo(300));
      expect(recent.last['msg'], 'uncaught');
      expect(recent.where((e) => e['tag'] == 'crash1').map((e) => e['msg']), [
        'before',
        'uncaught',
      ]);
      expect(_tagged(dir, 'crash1').map((l) => l['l']), ['info', 'fatal']);
    });

    test('attach returns the previous crash and renames it with a stamp', () async {
      log.fatal('crash2', 'uncaught', StateError('boom'), null);
      final crash = await withClock(
        Clock.fixed(DateTime.utc(2026, 12, 12, 8, 30)),
        () => log.attach(dir),
      );
      expect(crash, isNotNull);
      expect((crash!['entry']! as Map)['msg'], 'uncaught');
      expect(File('${dir.path}/last_crash.json').existsSync(), isFalse);
      expect(File('${dir.path}/crash-2026-12-12T08-30-00.000Z.json').existsSync(), isTrue);
    });

    test('an unreadable crash file is renamed and reported as none', () async {
      File('${dir.path}/last_crash.json').writeAsStringSync('{not json');
      final crash = await withClock(
        Clock.fixed(DateTime.utc(2026, 12, 12, 9)),
        () => log.attach(dir),
      );
      expect(crash, isNull);
      expect(File('${dir.path}/crash-2026-12-12T09-00-00.000Z.json').existsSync(), isTrue);
    });
  });

  group('attach', () {
    test('writes into the directory it is given, not into the previous one', () async {
      final other = await Directory.systemTemp.createTemp('biclou_log_other_');
      addTearDown(() => other.delete(recursive: true));
      log.e('move', 'first');
      await log.attach(other);
      log.e('move', 'second');
      expect(_tagged(dir, 'move').map((l) => l['msg']), ['first']);
      expect(_tagged(other, 'move').map((l) => l['msg']), ['second']);
    });

    test('flushes what was logged before', () async {
      log.i('early', 'before attach');
      final other = await Directory.systemTemp.createTemp('biclou_log_other_');
      addTearDown(() => other.delete(recursive: true));
      await log.attach(other);
      expect(_tagged(other, 'early').single['msg'], 'before attach');
    });

    test('prunes log and crash files older than 14 days', () async {
      final now = DateTime.now();
      final old = File('${dir.path}/biclou-2026-11-01.jsonl');
      final oldCrash = File('${dir.path}/crash-2026-11-01T00-00-00.000Z.json');
      final recent = File('${dir.path}/biclou-2026-12-10.jsonl');
      final other = File('${dir.path}/notes.txt');
      _touch(old, now.subtract(const Duration(days: 15)));
      _touch(oldCrash, now.subtract(const Duration(days: 20)));
      _touch(recent, now.subtract(const Duration(days: 2)));
      _touch(other, now.subtract(const Duration(days: 30)));

      await log.attach(dir);

      expect(old.existsSync(), isFalse);
      expect(oldCrash.existsSync(), isFalse);
      expect(recent.existsSync(), isTrue);
      expect(other.existsSync(), isTrue, reason: 'only log and crash files are managed');
    });

    test('prunes the oldest files beyond 25 MB in total', () async {
      final now = DateTime.now();
      final a = File('${dir.path}/biclou-2026-12-01.jsonl');
      final b = File('${dir.path}/biclou-2026-12-02.jsonl');
      final c = File('${dir.path}/biclou-2026-12-03.jsonl');
      _sparse(a, 10 << 20, now.subtract(const Duration(hours: 3)));
      _sparse(b, 10 << 20, now.subtract(const Duration(hours: 2)));
      _sparse(c, 10 << 20, now.subtract(const Duration(hours: 1)));

      await log.attach(dir);

      expect(c.existsSync(), isTrue);
      expect(b.existsSync(), isTrue);
      expect(a.existsSync(), isFalse);
    });
  });

  group('files', () {
    test('one file per day, named after the day', () async {
      final day1 = DateTime(2026, 12, 11, 23, 59);
      final day2 = DateTime(2026, 12, 12, 0, 1);
      withClock(Clock.fixed(day1), () => log.e('days', 'late'));
      withClock(Clock.fixed(day2), () => log.e('days', 'early'));
      expect(_logFiles(dir).map(_name), [
        'biclou-${_day(day1)}.jsonl',
        'biclou-${_day(day2)}.jsonl',
      ]);
    });

    test('rotates to a numbered part past 5 MB', () {
      final day = DateTime(2026, 12, 13, 10);
      withClock(Clock.fixed(day), () {
        log
          ..e('rotate', 'x' * (5 * 1024 * 1024 + 10))
          ..e('rotate', 'after');
      });
      final files = _logFiles(dir).map(_name).toList();
      expect(files, ['biclou-2026-12-13.2.jsonl', 'biclou-2026-12-13.jsonl']);
      expect(_read(File('${dir.path}/biclou-2026-12-13.2.jsonl')).single['msg'], 'after');
    });

    test('files() lists newest first, rotated parts after part 1 of the same day', () async {
      for (final name in [
        'biclou-2026-12-11.jsonl',
        'biclou-2026-12-12.jsonl',
        'biclou-2026-12-12.2.jsonl',
        'biclou-2026-12-12.10.jsonl',
      ]) {
        File('${dir.path}/$name').writeAsStringSync('{}\n');
      }
      final names = (await log.files()).map(_name).where((n) => n.endsWith('.jsonl')).toList();
      expect(names, [
        'biclou-2026-12-12.10.jsonl',
        'biclou-2026-12-12.2.jsonl',
        'biclou-2026-12-12.jsonl',
        'biclou-2026-12-11.jsonl',
      ]);
    });
  });

  group('exportBundle', () {
    test('writes the redacted header then every file, oldest first', () async {
      File('${dir.path}/biclou-2026-12-11.jsonl').writeAsStringSync('{"msg":"day 11"}\n');
      File('${dir.path}/biclou-2026-12-12.jsonl').writeAsStringSync('{"msg":"day 12 part 1"}\n');
      File('${dir.path}/biclou-2026-12-12.2.jsonl').writeAsStringSync('{"msg":"day 12 part 2"}\n');
      File('${dir.path}/crash-2026-12-12T08-30-00.000Z.json').writeAsStringSync('{"crash":true}');

      final out = await withClock(
        Clock.fixed(DateTime.utc(2026, 12, 12, 10, 15, 30)),
        () => log.exportBundle({'app': '1.0.0', 'token': 'secret-token'}),
      );
      addTearDown(() => out.delete());

      expect(out.path, endsWith('biclou-diagnostic-2026-12-12T10-15-30.txt'));
      final text = out.readAsStringSync();
      expect(text, startsWith('# Biclou diagnostic bundle\n'));
      expect(text, contains('"app": "1.0.0"'));
      expect(text, contains('"token": "<redacted>"'));
      expect(text, isNot(contains('secret-token')));

      final order = [
        'day 11',
        'day 12 part 1',
        'day 12 part 2',
        '# file crash-2026-12-12T08-30-00.000Z.json',
      ].map(text.indexOf).toList();
      expect(order, everyElement(greaterThan(0)));
      expect(order, orderedEquals([...order]..sort()));
    });
  });
}
