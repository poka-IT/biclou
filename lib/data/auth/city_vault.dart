import 'dart:async';
import 'dart:convert';

import '../../core/json.dart';
import '../../core/log/log.dart';

/// Secure persistence hooks (flutter_secure_storage in the app, a map in
/// tests).
abstract interface class SecretStore {
  Future<String?> read(String key);
  Future<void> write(String key, String? value);
}

/// One entry of the [SecretStore] holding a JSON record per city
/// (contract name), `{"toulouse": {...}, "lyon": {...}}`.
///
/// - The entry is read once, then kept in memory; every change rewrites it
///   whole, one write at a time, with the state of the moment the write
///   runs: two cities changing together never lose one another.
/// - [legacyKey] names the single-city entry this one replaces, a record
///   carrying its `contract`. The first load moves it under its contract,
///   writes the new entry, and only then deletes the old one, so that an
///   interruption never loses it.
/// - Nothing read here is ever logged: records hold tokens and codes.
class CityVault {
  CityVault(this._secrets, {required this.key, this.legacyKey});

  final SecretStore _secrets;
  final String key;
  final String? legacyKey;

  Map<String, Json>? _records;
  Future<void>? _loading;
  Future<void> _queue = Future<void>.value();

  /// Every city's record. Never throws: an unreadable entry reads as empty.
  Future<Map<String, Json>> load() async {
    await (_loading ??= _load());
    return Map.unmodifiable(_records!);
  }

  /// The record of [contract], or null.
  Future<Json?> read(String contract) async => (await load())[contract];

  /// Replaces the record of [contract]; null removes it. Completes once the
  /// entry is written; throws when the secure store refuses the write.
  Future<void> put(String contract, Json? record) async {
    await load();
    if (record == null) {
      _records!.remove(contract);
    } else {
      _records![contract] = record;
    }
    await _save();
  }

  /// Removes every city.
  Future<void> clear() async {
    await load();
    _records!.clear();
    await _save();
  }

  Future<void> _save() {
    final done = _queue.then((_) => _write());
    _queue = done.catchError((Object _) {});
    return done;
  }

  Future<void> _write() {
    final records = _records!;
    return _secrets.write(key, records.isEmpty ? null : jsonEncode(records));
  }

  Future<void> _load() async {
    final records = <String, Json>{};
    _records = records;
    final raw = await _readSafely(key);
    if (raw != null) {
      final decoded = _decode(raw);
      if (decoded == null) {
        log.w('auth', 'secure entry unreadable, dropped', data: {'key': key});
        await _deleteSafely(key);
      } else {
        for (final MapEntry(key: city, value: record) in decoded.entries) {
          if (record is Map) records[city] = record.cast<String, Object?>();
        }
      }
    }
    final legacy = legacyKey;
    if (legacy == null) return;
    final old = await _readSafely(legacy);
    if (old == null) return;
    if (raw == null) {
      final record = _decode(old);
      final city = record?.str('contract');
      if (record != null && city != null && city.isNotEmpty) {
        records[city] = record;
        try {
          await _write();
          log.i('auth', 'secure entry moved to one record per city', {'key': key});
        } catch (e) {
          // This run keeps the record in memory; the next launch migrates
          // again from the entry left in place.
          log.w('auth', 'secure entry not migrated', data: {'key': key}, error: e);
          return;
        }
      } else {
        log.w('auth', 'legacy secure entry unreadable, dropped', data: {'key': legacy});
      }
    }
    await _deleteSafely(legacy);
  }

  Json? _decode(String raw) {
    try {
      final json = jsonDecode(raw);
      return json is Map ? json.cast<String, Object?>() : null;
    } catch (_) {
      return null;
    }
  }

  Future<String?> _readSafely(String key) async {
    try {
      return await _secrets.read(key);
    } catch (e) {
      log.w('auth', 'secure entry not readable', data: {'key': key}, error: e);
      return null;
    }
  }

  Future<void> _deleteSafely(String key) async {
    try {
      await _secrets.write(key, null);
    } catch (e) {
      log.w('auth', 'secure entry not deleted', data: {'key': key}, error: e);
    }
  }
}
