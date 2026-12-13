import 'dart:async';

import 'package:biclou/core/geo.dart';
import 'package:biclou/core/kv_store.dart';
import 'package:biclou/core/pref_keys.dart';
import 'package:biclou/state/location.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/builders.dart';
import '../support/fakes.dart';

/// A source whose position stream stays open, as the receiver of a phone
/// that does not move.
final class _OpenSource implements LocationSource {
  // ignore: close_sinks, left open on purpose: the stream of a phone at rest.
  final positionsStream = StreamController<UserLocation>();
  UserLocation? last;

  @override
  Future<void> ensurePermission() async {}

  @override
  Future<UserLocation?> lastKnown() async => last;

  @override
  Stream<UserLocation> positions() => positionsStream.stream;

  @override
  Future<void> openSettingsFor(String? code) async {}
}

void main() {
  final fix = UserLocation(capitole, accuracy: 5, at: DateTime.utc(2026, 12, 12));

  test('the last known position first, then the fixes, each saved', () async {
    final source = _OpenSource()..last = fix;
    final prefs = MemoryKeyValueStore();
    final container = testContainer(
      overrides: testOverrides(prefs: prefs, location: source),
    );
    addTearDown(container.dispose);
    final seen = <UserLocation>[];
    container.listen(userLocationProvider, (_, next) {
      if (next.value case final v?) seen.add(v);
    });

    await pumpEventQueue();
    final moved = UserLocation(north(capitole, 100), accuracy: 5, at: DateTime.utc(2026, 12, 12));
    source.positionsStream.add(moved);
    await pumpEventQueue();

    expect(seen, [fix, moved]);
    expect(prefs.getString(PrefKeys.lastPosition), isNotNull);
  });

  test('no listener left: the position stream closes at once, without waiting for a fix', () async {
    final source = _OpenSource();
    final container = testContainer(overrides: testOverrides(location: source));
    addTearDown(container.dispose);
    final sub = container.listen(userLocationProvider, (_, _) {});
    await pumpEventQueue();
    expect(source.positionsStream.hasListener, isTrue);

    sub.close();
    await pumpEventQueue();

    expect(
      source.positionsStream.hasListener,
      isFalse,
      reason: 'a phone that does not move sends no fix: the GPS would stay on',
    );
  });
}
