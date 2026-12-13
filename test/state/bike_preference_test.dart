import 'package:biclou/core/kv_store.dart';
import 'package:biclou/core/pref_keys.dart';
import 'package:biclou/domain/planner.dart';
import 'package:biclou/state/bike_preference.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';

void main() {
  test('no preference by default: the best bike of any kind', () {
    final c = testContainer(overrides: testOverrides());
    addTearDown(c.dispose);
    expect(c.read(preferredBikeProvider), BikeChoice.any);
  });

  test('a choice is kept, and read back', () {
    final prefs = MemoryKeyValueStore();
    final c = testContainer(overrides: testOverrides(prefs: prefs));
    addTearDown(c.dispose);
    c.read(preferredBikeProvider.notifier).set(BikeChoice.electric);
    expect(c.read(preferredBikeProvider), BikeChoice.electric);
    expect(prefs.getString(PrefKeys.preferredBike), 'electric');

    final again = testContainer(overrides: testOverrides(prefs: prefs));
    addTearDown(again.dispose);
    expect(again.read(preferredBikeProvider), BikeChoice.electric);
  });

  test('an unknown saved value falls back on no preference', () {
    final c = testContainer(
      overrides: testOverrides(prefs: MemoryKeyValueStore({PrefKeys.preferredBike: 'tandem'})),
    );
    addTearDown(c.dispose);
    expect(c.read(preferredBikeProvider), BikeChoice.any);
  });
}
