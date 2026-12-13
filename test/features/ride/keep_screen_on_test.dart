import 'package:biclou/core/kv_store.dart';
import 'package:biclou/core/pref_keys.dart';
import 'package:biclou/features/ride/keep_screen_on.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fakes.dart';

void main() {
  final overridesOf = Expando<List<Override>>();

  Future<void> pump(
    WidgetTester tester,
    FakeScreenWake screen, {
    required bool when,
    bool visible = true,
    bool mounted = true,
    KeyValueStore? prefs,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        // The same overrides at each pump: the scope keeps its container.
        overrides: overridesOf[screen] ??= testOverrides(screen: screen, prefs: prefs),
        child: TickerMode(
          enabled: visible,
          child: mounted ? KeepScreenOn(when: when, child: const SizedBox()) : const SizedBox(),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('riding: on, and off once the ride ends', (tester) async {
    final screen = FakeScreenWake();
    await pump(tester, screen, when: true);
    expect(screen.calls, [true]);
    await pump(tester, screen, when: false);
    expect(screen.calls, [true, false]);
  });

  testWidgets('leaving the screen lets it sleep', (tester) async {
    final screen = FakeScreenWake();
    await pump(tester, screen, when: true);
    await pump(tester, screen, when: true, mounted: false);
    expect(screen.calls, [true, false]);
  });

  testWidgets('another tab in front: off, back on when shown again', (tester) async {
    final screen = FakeScreenWake();
    await pump(tester, screen, when: true);
    await pump(tester, screen, when: true, visible: false);
    expect(screen.calls, [true, false]);
    await pump(tester, screen, when: true);
    expect(screen.calls, [true, false, true]);
  });

  testWidgets('the preference turned off: never on', (tester) async {
    final screen = FakeScreenWake();
    await pump(
      tester,
      screen,
      when: true,
      prefs: MemoryKeyValueStore({PrefKeys.rideScreenOn: 'false'}),
    );
    expect(screen.calls, isEmpty);
  });
}
