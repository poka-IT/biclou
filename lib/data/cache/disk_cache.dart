import 'dart:convert';
import 'dart:io';

import 'package:clock/clock.dart';

import '../../core/log/log.dart';

/// A cached payload and when it was fetched.
final class Cached<T> {
  const Cached(this.value, this.savedAt);
  final T value;
  final DateTime savedAt;

  Duration get age => clock.now().difference(savedAt);
}

/// Raw API payloads kept on disk so that a cold start shows the last known
/// state at once, before the network answers. Writes are atomic (temp file
/// then rename): a crash mid-write never leaves a truncated cache.
class DiskCache {
  DiskCache(this.dir);

  final Directory dir;

  File _file(String key) => File('${dir.path}/${key.replaceAll(RegExp(r'[^\w.-]'), '_')}.json');

  Future<Cached<Object?>?> read(String key) async {
    final f = _file(key);
    try {
      if (!f.existsSync()) return null;
      final json = jsonDecode(await f.readAsString());
      if (json is! Map) return null;
      final saved = DateTime.tryParse('${json['savedAt']}');
      if (saved == null) return null;
      return Cached(json['data'], saved);
    } catch (e) {
      log.w('cache', 'unreadable cache entry dropped', data: {'key': key}, error: e);
      try {
        await f.delete();
      } catch (_) {}
      return null;
    }
  }

  Future<void> write(String key, Object? data) async {
    final f = _file(key);
    final tmp = File('${f.path}.tmp');
    try {
      await dir.create(recursive: true);
      await tmp.writeAsString(
        jsonEncode({'savedAt': clock.now().toIso8601String(), 'data': data}),
        flush: true,
      );
      await tmp.rename(f.path);
    } catch (e) {
      log.w('cache', 'cache write failed', data: {'key': key}, error: e);
    }
  }

  Future<void> remove(String key) async {
    try {
      await _file(key).delete();
    } catch (_) {}
  }

  /// Removes every entry whose key starts with [prefix] (e.g. on logout).
  Future<void> removePrefix(String prefix) async {
    if (!dir.existsSync()) return;
    await for (final e in dir.list()) {
      final name = e.uri.pathSegments.last;
      if (e is File && name.startsWith(prefix.replaceAll(RegExp(r'[^\w.-]'), '_'))) {
        try {
          await e.delete();
        } catch (_) {}
      }
    }
  }
}
