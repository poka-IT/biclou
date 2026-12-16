import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';

import 'package:clock/clock.dart';

import '../error/failure.dart';
import 'redact.dart';

/// The app-wide journal. One JSON object per line, in daily files under the
/// log directory (see docs/diagnostics.md for where it lives on each
/// platform and how to pull it). Available before Riverpod starts, so that
/// bootstrap and zone errors are caught too.
final AppLog log = AppLog._();

enum LogLevel { debug, info, warn, error, fatal }

final class LogEntry {
  LogEntry({
    required this.time,
    required this.seq,
    required this.level,
    required this.tag,
    required this.msg,
    this.data,
    this.error,
    this.stack,
    this.ref,
  });

  final DateTime time;
  final int seq;
  final LogLevel level;
  final String tag;
  final String msg;
  final Map<String, Object?>? data;
  final String? error;
  final String? stack;
  final String? ref;

  Map<String, Object?> toJson() => {
    't': time.toIso8601String(),
    'n': seq,
    'l': level.name,
    'tag': tag,
    'msg': msg,
    'data': ?data,
    'err': ?error,
    'ref': ?ref,
    'stack': ?stack,
  };

  String toLine() => jsonEncode(toJson(), toEncodable: (o) => '$o');

  @override
  String toString() {
    final b = StringBuffer('${time.toIso8601String().substring(11, 23)} ')
      ..write('${level.name[0].toUpperCase()}/$tag ')
      ..write(msg);
    if (ref != null) b.write(' [ref $ref]');
    if (data != null && data!.isNotEmpty) b.write(' ${jsonEncode(data, toEncodable: (o) => '$o')}');
    if (error != null) b.write(' !! $error');
    return b.toString();
  }
}

final class AppLog {
  AppLog._();

  static const _memory = 2000;
  static const _maxFileBytes = 5 * 1024 * 1024;
  static const _maxTotalBytes = 25 * 1024 * 1024;
  static const _keepDays = 14;

  final _recent = ListQueue<LogEntry>();
  final _pending = <String>[];
  final _listeners = StreamController<LogEntry>.broadcast();
  int _seq = 0;
  Directory? _dir;
  RandomAccessFile? _file;
  String? _fileDay;
  int _fileBytes = 0;
  int _filePart = 1;
  Timer? _flushTimer;

  /// Session identifier, written on every export to tie lines to one run.
  final String session = newRef();

  /// Where lines are echoed: `debugPrint` in the app (logcat, Xcode
  /// console), nothing in tests. Pure Dart, so the data layer stays free of
  /// Flutter.
  void Function(String line)? console;

  /// Keeps and echoes debug entries (debug builds).
  bool verbose = false;

  /// Writes each kept line to the file at once instead of within a second;
  /// turning it on writes the pending lines. Set while the app is out of
  /// the front: the system may kill the process there, and a native crash
  /// leaves no time to flush (2026-12-16: a ride ended in the background,
  /// and nothing reached the file after the last flush).
  bool get writeThrough => _writeThrough;
  set writeThrough(bool on) {
    _writeThrough = on;
    if (on) _flushSync();
  }

  bool _writeThrough = false;

  Directory? get directory => _dir;
  List<LogEntry> get recent => List.unmodifiable(_recent);
  Stream<LogEntry> get entries => _listeners.stream;

  void d(String tag, String msg, [Map<String, Object?>? data]) =>
      _add(LogLevel.debug, tag, msg, data: data);

  void i(String tag, String msg, [Map<String, Object?>? data]) =>
      _add(LogLevel.info, tag, msg, data: data);

  void w(String tag, String msg, {Map<String, Object?>? data, Object? error, StackTrace? stack}) =>
      _add(LogLevel.warn, tag, msg, data: data, error: error, stack: stack);

  void e(String tag, String msg, {Map<String, Object?>? data, Object? error, StackTrace? stack}) =>
      _add(LogLevel.error, tag, msg, data: data, error: error, stack: stack);

  /// An uncaught error. Written to disk synchronously and copied to
  /// `last_crash.json` with the recent history.
  void fatal(String tag, String msg, Object error, StackTrace? stack) {
    final entry = _add(LogLevel.fatal, tag, msg, error: error, stack: stack);
    _flushSync();
    final dir = _dir;
    if (dir == null) return;
    try {
      final crash = {
        'session': session,
        'entry': entry.toJson(),
        'recent': [
          for (final e in _recent.toList().reversed.take(300).toList().reversed) e.toJson(),
        ],
      };
      File('${dir.path}/last_crash.json')
          .writeAsStringSync(const JsonEncoder.withIndent(' ').convert(crash), flush: true);
    } catch (_) {}
  }

  /// Logs an [AppFailure] with its reference, at a level matching its kind.
  void failure(String tag, AppFailure f, [String? msg]) {
    final level = switch (f.kind) {
      FailureKind.unexpected || FailureKind.badResponse => LogLevel.error,
      FailureKind.cancelled => LogLevel.debug,
      _ => LogLevel.warn,
    };
    _add(
      level,
      tag,
      msg ?? 'failure ${f.kind.name}',
      data: f.toLog(),
      error: f.cause,
      stack: f.kind == FailureKind.unexpected ? f.stack : null,
      ref: f.ref,
    );
  }

  LogEntry _add(
    LogLevel level,
    String tag,
    String msg, {
    Map<String, Object?>? data,
    Object? error,
    StackTrace? stack,
    String? ref,
  }) {
    final entry = LogEntry(
      time: clock.now().toUtc(),
      seq: ++_seq,
      level: level,
      tag: tag,
      msg: redactString(msg),
      data: data == null ? null : redactMap(data),
      error: error == null ? null : redactString(clip('${error.runtimeType}: $error', 4000)),
      stack: stack == null ? null : clip(stack.toString(), 6000),
      ref: ref,
    );
    _recent.addLast(entry);
    while (_recent.length > _memory) {
      _recent.removeFirst();
    }
    if (verbose || level.index >= LogLevel.warn.index) {
      console?.call(entry.toString());
    }
    if (level != LogLevel.debug || verbose) {
      _pending.add(entry.toLine());
      if (_writeThrough || level.index >= LogLevel.error.index) {
        _flushSync();
      } else {
        _flushTimer ??= Timer(const Duration(seconds: 1), _flushSync);
      }
    }
    if (_listeners.hasListener) _listeners.add(entry);
    return entry;
  }

  /// Opens the log directory, flushes what was logged before, prunes old
  /// files and returns the crash report left by the previous run, if any.
  Future<Map<String, Object?>?> attach(Directory dir) async {
    await dir.create(recursive: true);
    if (dir.path != _dir?.path) {
      // A file opened in another directory must not keep receiving lines.
      try {
        _file?.closeSync();
      } catch (_) {}
      _file = null;
      _fileDay = null;
    }
    _dir = dir;
    Map<String, Object?>? previousCrash;
    final crash = File('${dir.path}/last_crash.json');
    if (await crash.exists()) {
      try {
        previousCrash = (jsonDecode(await crash.readAsString()) as Map).cast<String, Object?>();
      } catch (_) {}
      final stamp = clock.now().toUtc().toIso8601String().replaceAll(':', '-');
      await crash.rename('${dir.path}/crash-$stamp.json');
    }
    await _prune(dir);
    _flushSync();
    return previousCrash;
  }

  Future<void> _prune(Directory dir) async {
    final files = await dir
        .list()
        .where((e) => e is File && (e.path.endsWith('.jsonl') || e.path.contains('/crash-')))
        .cast<File>()
        .toList();
    final stats = <File, FileStat>{for (final f in files) f: await f.stat()};
    files.sort((a, b) => stats[b]!.modified.compareTo(stats[a]!.modified));
    final cutoff = clock.now().subtract(const Duration(days: _keepDays));
    var total = 0;
    for (final f in files) {
      final s = stats[f]!;
      total += s.size;
      if (s.modified.isBefore(cutoff) || total > _maxTotalBytes) {
        try {
          await f.delete();
        } catch (_) {}
      }
    }
  }

  void _flushSync() {
    _flushTimer?.cancel();
    _flushTimer = null;
    final dir = _dir;
    if (dir == null || _pending.isEmpty) return;
    try {
      final file = _openFile(dir);
      final chunk = '${_pending.join('\n')}\n';
      _pending.clear();
      file.writeStringSync(chunk);
      file.flushSync();
      _fileBytes += chunk.length;
    } catch (err) {
      _pending.clear();
      console?.call('log: write failed: $err');
    }
  }

  RandomAccessFile _openFile(Directory dir) {
    final day = clock.now().toIso8601String().substring(0, 10);
    if (_file != null && day == _fileDay && _fileBytes < _maxFileBytes) return _file!;
    _file?.closeSync();
    if (day != _fileDay) _filePart = 1;
    if (_file != null && day == _fileDay) _filePart++;
    _fileDay = day;
    final suffix = _filePart == 1 ? '' : '.$_filePart';
    final f = File('${dir.path}/biclou-$day$suffix.jsonl');
    _file = f.openSync(mode: FileMode.append);
    _fileBytes = f.lengthSync();
    return _file!;
  }

  /// Log files, newest first.
  Future<List<File>> files() async {
    final dir = _dir;
    if (dir == null || !await dir.exists()) return const [];
    final out = await dir.list().where((e) => e is File).cast<File>().toList();
    out.sort((a, b) => _sortKey(b).compareTo(_sortKey(a)));
    return out;
  }

  static final _part = RegExp(r'^(biclou-\d{4}-\d{2}-\d{2})(?:\.(\d+))?\.jsonl$');

  /// File name with its part number padded: `biclou-D.jsonl` (part 1)
  /// sorts before `biclou-D.2.jsonl`, which sorts before `biclou-D.10.jsonl`.
  static String _sortKey(File f) {
    final name = f.uri.pathSegments.last;
    final m = _part.firstMatch(name);
    return m == null ? name : '${m[1]}.${(m[2] ?? '1').padLeft(4, '0')}.jsonl';
  }

  /// Writes one text file holding [header] then every log and crash file,
  /// oldest first, for sharing. Returns its path.
  Future<File> exportBundle(Map<String, Object?> header) async {
    _flushSync();
    final dir = _dir ?? Directory.systemTemp;
    final stamp = clock.now().toUtc().toIso8601String().replaceAll(':', '-').substring(0, 19);
    final out = File('${Directory.systemTemp.path}/biclou-diagnostic-$stamp.txt');
    final sink = out.openWrite();
    sink.writeln('# Biclou diagnostic bundle');
    sink.writeln(const JsonEncoder.withIndent('  ').convert(redactMap(header)));
    for (final f in (await files()).reversed) {
      sink.writeln('\n# file ${f.uri.pathSegments.last}');
      await sink.addStream(f.openRead());
    }
    if (_dir == null) {
      sink.writeln('\n# memory (log directory unavailable)');
      for (final e in _recent) {
        sink.writeln(e.toLine());
      }
    }
    await sink.close();
    log.i('log', 'diagnostic bundle exported', {'bytes': await out.length(), 'dir': dir.path});
    return out;
  }
}
