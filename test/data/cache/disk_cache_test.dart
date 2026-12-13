import 'dart:convert';
import 'dart:io';

import 'package:biclou/data/cache/disk_cache.dart';
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory dir;
  late DiskCache cache;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('biclou_cache_test_');
    cache = DiskCache(Directory('${dir.path}/cache'));
  });

  tearDown(() => dir.delete(recursive: true));

  List<String> names() => cache.dir.existsSync()
      ? (cache.dir.listSync().map((e) => e.uri.pathSegments.last).toList()..sort())
      : [];

  test('reading a missing key answers null', () async {
    expect(await cache.read('stations.toulouse'), isNull);
  });

  test('writes then reads back the payload and when it was saved', () async {
    final saved = DateTime(2026, 12, 12, 9, 30);
    await withClock(
      Clock.fixed(saved),
      () => cache.write('stations.toulouse', [
        {'number': 1},
      ]),
    );
    final c = await cache.read('stations.toulouse');
    expect(c!.value, [
      {'number': 1},
    ]);
    expect(c.savedAt, saved);
    final age = withClock(Clock.fixed(saved.add(const Duration(minutes: 3))), () => c.age);
    expect(age, const Duration(minutes: 3));
  });

  test('creates the directory on first write', () async {
    expect(cache.dir.existsSync(), isFalse);
    await cache.write('k', 1);
    expect(cache.dir.existsSync(), isTrue);
  });

  test('a write replaces the previous value and leaves no temporary file', () async {
    await cache.write('k', 'one');
    await cache.write('k', 'two');
    expect((await cache.read('k'))!.value, 'two');
    expect(names(), ['k.json']);
  });

  test('null is a value', () async {
    await cache.write('k', null);
    final c = await cache.read('k');
    expect(c, isNotNull);
    expect(c!.value, isNull);
  });

  test('keys are turned into safe file names', () async {
    await cache.write('account/acc-1:trips?page=2', {'a': 1});
    expect(names(), ['account_acc-1_trips_page_2.json']);
    expect((await cache.read('account/acc-1:trips?page=2'))!.value, {'a': 1});
  });

  test('an unreadable entry is dropped and reads as null', () async {
    await cache.write('k', 1);
    File('${cache.dir.path}/k.json').writeAsStringSync('{"savedAt": "2026-12-');
    expect(await cache.read('k'), isNull);
    expect(names(), isEmpty);
  });

  test('an entry without a valid savedAt reads as null', () async {
    await cache.dir.create(recursive: true);
    File('${cache.dir.path}/a.json').writeAsStringSync(jsonEncode({'data': 1}));
    File('${cache.dir.path}/b.json').writeAsStringSync(jsonEncode([1, 2]));
    expect(await cache.read('a'), isNull);
    expect(await cache.read('b'), isNull);
  });

  test('a write that cannot be encoded leaves the previous value', () async {
    await cache.write('k', 'kept');
    await cache.write('k', {'bad': Object()});
    expect((await cache.read('k'))!.value, 'kept');
  });

  test('remove deletes one entry and ignores a missing one', () async {
    await cache.write('a', 1);
    await cache.write('b', 2);
    await cache.remove('a');
    await cache.remove('missing');
    expect(names(), ['b.json']);
  });

  test('removePrefix deletes the entries of a prefix only', () async {
    await cache.write('account/acc-1/trips', 1);
    await cache.write('account/acc-1/profile', 2);
    await cache.write('stations.toulouse', 3);
    await cache.removePrefix('account/');
    expect(names(), ['stations.toulouse.json']);
  });

  test('removePrefix on a missing directory does nothing', () async {
    await cache.removePrefix('account/');
    expect(cache.dir.existsSync(), isFalse);
  });
}
