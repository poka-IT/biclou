import 'package:biclou/core/kv_store.dart';
import 'package:biclou/core/pref_keys.dart';
import 'package:biclou/state/appearance.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';

void main() {
  test('follows the system until the user chooses', () {
    final c = testContainer(overrides: testOverrides());
    addTearDown(c.dispose);
    expect(c.read(themeSettingProvider), ThemeChoice.system);
    expect(c.read(darkThemeProvider(true)), isTrue);
    expect(c.read(darkThemeProvider(false)), isFalse);
  });

  test('a choice applies at once, is kept, and is read back at the next launch', () {
    final prefs = MemoryKeyValueStore();
    final c = testContainer(overrides: testOverrides(prefs: prefs));
    addTearDown(c.dispose);
    final dark = c.listen(darkThemeProvider(true), (_, _) {});

    c.read(themeSettingProvider.notifier).set(ThemeChoice.light);
    expect(dark.read(), isFalse, reason: 'light wins over a dark system');
    expect(prefs.getString(PrefKeys.theme), 'light');

    final next = testContainer(overrides: testOverrides(prefs: prefs));
    addTearDown(next.dispose);
    expect(next.read(themeSettingProvider), ThemeChoice.light);
    expect(next.read(darkThemeProvider(true)), isFalse);
  });

  test('dark wins over a light system', () {
    final c = testContainer(
      overrides: testOverrides(prefs: MemoryKeyValueStore({PrefKeys.theme: 'dark'})),
    );
    addTearDown(c.dispose);
    expect(c.read(darkThemeProvider(false)), isTrue);
  });
}
