import 'dart:async';
import 'dart:convert';

import 'package:biclou/data/auth/city_vault.dart';
import 'package:flutter_test/flutter_test.dart';

/// A secure store whose writes can be held, counted or refused.
final class _Secrets implements SecretStore {
  _Secrets([Map<String, String>? initial]) : values = {...?initial};

  final Map<String, String> values;
  final written = <String, List<String?>>{};

  /// When set, each write waits for it.
  Completer<void>? gate;
  Object? failWrites;
  Object? failReads;

  @override
  Future<String?> read(String key) async {
    if (failReads != null) throw failReads!;
    return values[key];
  }

  @override
  Future<void> write(String key, String? value) async {
    await gate?.future;
    if (failWrites != null) throw failWrites!;
    (written[key] ??= []).add(value);
    if (value == null) {
      values.remove(key);
    } else {
      values[key] = value;
    }
  }
}

void main() {
  const key = 'test.v2';
  const legacy = 'test.v1';

  late _Secrets secrets;
  late CityVault vault;

  setUp(() {
    secrets = _Secrets();
    vault = CityVault(secrets, key: key, legacyKey: legacy);
  });

  Map<String, Object?> stored() => (jsonDecode(secrets.values[key]!) as Map).cast();

  group('load', () {
    test('nothing stored: empty, nothing written', () async {
      expect(await vault.load(), isEmpty);
      expect(secrets.written, isEmpty);
    });

    test('reads one record per city', () async {
      secrets.values[key] = jsonEncode({
        'toulouse': {'n': 1},
        'lyon': {'n': 2},
      });
      final all = await vault.load();
      expect(all.keys, unorderedEquals(['toulouse', 'lyon']));
      expect(all['lyon'], {'n': 2});
    });

    test('an unreadable entry is dropped', () async {
      secrets.values[key] = '{not json';
      expect(await vault.load(), isEmpty);
      expect(secrets.values.containsKey(key), isFalse);
    });

    test('a record that is not an object is skipped, the others stay', () async {
      secrets.values[key] = jsonEncode({
        'toulouse': {'n': 1},
        'lyon': 'garbage',
      });
      expect((await vault.load()).keys, ['toulouse']);
    });

    test('a failing secure store reads as empty and never throws', () async {
      secrets.failReads = StateError('keystore');
      expect(await vault.load(), isEmpty);
    });

    test('reads the store once', () async {
      secrets.values[key] = jsonEncode({
        'toulouse': {'n': 1},
      });
      await vault.load();
      secrets.values[key] = jsonEncode(<String, Object?>{});
      expect((await vault.load()).keys, ['toulouse']);
    });
  });

  group('migration from the single-city record', () {
    test('the legacy record moves under its contract, then the legacy entry goes', () async {
      secrets.values[legacy] = jsonEncode({'contract': 'toulouse', 'n': 1});
      final all = await vault.load();
      expect(all, {
        'toulouse': {'contract': 'toulouse', 'n': 1},
      });
      expect(stored()['toulouse'], {'contract': 'toulouse', 'n': 1});
      expect(secrets.values.containsKey(legacy), isFalse);
    });

    test('the new entry is written before the legacy one is deleted', () async {
      secrets.values[legacy] = jsonEncode({'contract': 'toulouse', 'n': 1});
      final order = <String>[];
      final recording = _Recording(secrets, order);
      await CityVault(recording, key: key, legacyKey: legacy).load();
      expect(order, ['write $key', 'delete $legacy']);
    });

    test('a failed write keeps the legacy entry for the next launch', () async {
      secrets.values[legacy] = jsonEncode({'contract': 'toulouse', 'n': 1});
      secrets.failWrites = StateError('keystore');
      final all = await vault.load();
      expect(all.keys, ['toulouse'], reason: 'this run still has the record');
      expect(secrets.values.containsKey(legacy), isTrue);
    });

    test('a legacy entry left by an interrupted migration is deleted', () async {
      secrets.values[key] = jsonEncode({
        'toulouse': {'contract': 'toulouse', 'n': 2},
      });
      secrets.values[legacy] = jsonEncode({'contract': 'toulouse', 'n': 1});
      expect((await vault.load())['toulouse'], {'contract': 'toulouse', 'n': 2});
      expect(secrets.values.containsKey(legacy), isFalse);
    });

    test('a legacy record without contract is dropped', () async {
      secrets.values[legacy] = jsonEncode({'n': 1});
      expect(await vault.load(), isEmpty);
      expect(secrets.values.containsKey(legacy), isFalse);
      expect(secrets.values.containsKey(key), isFalse);
    });

    test('an unreadable legacy record is dropped', () async {
      secrets.values[legacy] = 'garbage';
      expect(await vault.load(), isEmpty);
      expect(secrets.values.containsKey(legacy), isFalse);
    });
  });

  group('put', () {
    test('adds and replaces one city, keeps the others', () async {
      await vault.put('toulouse', {'n': 1});
      await vault.put('lyon', {'n': 2});
      await vault.put('toulouse', {'n': 3});
      expect(stored(), {
        'toulouse': {'n': 3},
        'lyon': {'n': 2},
      });
    });

    test('null removes the city; the last one removes the entry', () async {
      await vault.put('toulouse', {'n': 1});
      await vault.put('lyon', {'n': 2});
      await vault.put('toulouse', null);
      expect(stored().keys, ['lyon']);
      await vault.put('lyon', null);
      expect(secrets.values.containsKey(key), isFalse);
    });

    test('a put before the first load keeps the stored cities', () async {
      secrets.values[key] = jsonEncode({
        'toulouse': {'n': 1},
      });
      await vault.put('lyon', {'n': 2});
      expect(stored().keys, unorderedEquals(['toulouse', 'lyon']));
    });

    test('concurrent puts never lose one another', () async {
      await vault.load();
      secrets.gate = Completer<void>();
      final a = vault.put('toulouse', {'n': 1});
      final b = vault.put('lyon', {'n': 2});
      final c = vault.put('nantes', {'n': 3});
      secrets.gate!.complete();
      await Future.wait([a, b, c]);
      expect(stored().keys, unorderedEquals(['toulouse', 'lyon', 'nantes']));
    });

    test('the store is written one write at a time, the last with the latest state', () async {
      await vault.load();
      secrets.gate = Completer<void>();
      final a = vault.put('toulouse', {'n': 1});
      final b = vault.put('toulouse', {'n': 2});
      secrets.gate!.complete();
      await Future.wait([a, b]);
      final last = jsonDecode(secrets.written[key]!.last!) as Map;
      expect(last['toulouse'], {'n': 2});
    });

    test('a failed write is reported to its caller and does not block the next', () async {
      await vault.load();
      secrets.failWrites = StateError('keystore');
      await expectLater(vault.put('toulouse', {'n': 1}), throwsStateError);
      secrets.failWrites = null;
      await vault.put('lyon', {'n': 2});
      expect(stored().keys, unorderedEquals(['toulouse', 'lyon']));
    });

    test('clear removes every city', () async {
      await vault.put('toulouse', {'n': 1});
      await vault.put('lyon', {'n': 2});
      await vault.clear();
      expect(await vault.load(), isEmpty);
      expect(secrets.values.containsKey(key), isFalse);
    });
  });
}

/// Records the order of writes and deletions.
final class _Recording implements SecretStore {
  _Recording(this.inner, this.order);

  final SecretStore inner;
  final List<String> order;

  @override
  Future<String?> read(String key) => inner.read(key);

  @override
  Future<void> write(String key, String? value) {
    order.add('${value == null ? 'delete' : 'write'} $key');
    return inner.write(key, value);
  }
}
