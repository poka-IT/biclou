import 'package:biclou/core/kv_store.dart';
import 'package:biclou/core/pref_keys.dart';
import 'package:biclou/state/screen_wake.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';

void main() {
  test('the first hold keeps the screen on, the last release lets it sleep', () {
    final screen = FakeScreenWake();
    final c = testContainer(overrides: testOverrides(screen: screen));
    addTearDown(c.dispose);
    final holds = c.read(screenWakeHoldsProvider.notifier);

    holds.hold();
    holds.hold();
    expect(screen.calls, [true], reason: 'a second screen changes nothing');
    holds.release();
    expect(screen.calls, [true], reason: 'one screen still wants it');
    holds.release();
    expect(screen.calls, [true, false]);
    holds.release();
    expect(screen.calls, [true, false], reason: 'an extra release is ignored');
    expect(c.read(screenWakeHoldsProvider), 0);
  });

  group('ride screen preference', () {
    test('on by default', () {
      final c = testContainer(overrides: testOverrides());
      addTearDown(c.dispose);
      expect(c.read(rideScreenOnChoiceProvider), isTrue);
    });

    test('turned off: kept, and read back', () {
      final prefs = MemoryKeyValueStore();
      final c = testContainer(overrides: testOverrides(prefs: prefs));
      addTearDown(c.dispose);
      c.read(rideScreenOnChoiceProvider.notifier).set(false);
      expect(c.read(rideScreenOnChoiceProvider), isFalse);
      expect(prefs.getString(PrefKeys.rideScreenOn), 'false');

      final next = testContainer(overrides: testOverrides(prefs: prefs));
      addTearDown(next.dispose);
      expect(next.read(rideScreenOnChoiceProvider), isFalse);
    });
  });
}
