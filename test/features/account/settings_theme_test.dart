import 'package:biclou/app/app.dart';
import 'package:biclou/app/router.dart';
import 'package:biclou/core/kv_store.dart';
import 'package:biclou/core/pref_keys.dart';
import 'package:biclou/features/account/settings_screen.dart';
import 'package:biclou/ui/theme/tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fakes.dart';

/// The whole app on in-memory fakes, opened on Préférences.
void main() {
  setUpAll(() => initializeDateFormatting('fr'));
  tearDown(() => Palette.use(PaletteScheme.dark));

  final contracts = [
    {
      'id': 1,
      'name': 'toulouse',
      'commercialName': 'vélôToulouse',
      'geoPosition': {'latitude': '43.6045', 'longitude': '1.444'},
    },
  ];

  Future<void> openSettings(WidgetTester tester, KeyValueStore prefs) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: testOverrides(
          prefs: prefs,
          stationsApi: FakeStationsApi(contracts: contracts),
        ),
        retry: (_, _) => null,
        child: const BiclouApp(),
      ),
    );
    await tester.pump();
    ProviderScope.containerOf(tester.element(find.byType(BiclouApp)))
        .read(routerProvider)
        .go('/account/settings');
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
  }

  Brightness shown(WidgetTester tester) =>
      Theme.of(tester.element(find.byType(SettingsScreen))).brightness;

  Future<void> choose(WidgetTester tester, String choice) async {
    await tester.tap(find.byKey(const Key('settings.theme')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key('settings.theme.$choice')));
    await tester.pumpAndSettle();
  }

  testWidgets('Système follows the phone; Clair and Sombre apply at once and are kept', (
    tester,
  ) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    final prefs = MemoryKeyValueStore({PrefKeys.city: 'toulouse'});
    await openSettings(tester, prefs);
    expect(shown(tester), Brightness.dark);
    expect(find.text('Système'), findsOneWidget);

    await choose(tester, 'light');
    expect(prefs.getString(PrefKeys.theme), 'light');
    expect(shown(tester), Brightness.light);
    expect(Palette.isDark, isFalse);
    expect(find.text('Clair'), findsOneWidget);
    expect(
      tester.widget<Text>(find.text('Thème')).style?.color,
      PaletteScheme.light.text,
      reason: 'the screen redrawn with the light tokens',
    );

    await choose(tester, 'system');
    expect(prefs.getString(PrefKeys.theme), 'system');
    expect(shown(tester), Brightness.dark);

    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    await tester.pumpAndSettle();
    expect(shown(tester), Brightness.light, reason: 'the phone turned light');

    await choose(tester, 'dark');
    expect(prefs.getString(PrefKeys.theme), 'dark');
    expect(shown(tester), Brightness.dark);
    expect(find.text('Sombre'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('a saved choice is in use from the first frame', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await tester.pumpWidget(
      ProviderScope(
        overrides: testOverrides(
          prefs: MemoryKeyValueStore({PrefKeys.city: 'toulouse', PrefKeys.theme: 'light'}),
          stationsApi: FakeStationsApi(contracts: contracts),
        ),
        retry: (_, _) => null,
        child: const BiclouApp(),
      ),
    );
    expect(Palette.isDark, isFalse);
    expect(Theme.of(tester.element(find.byType(Navigator).first)).brightness, Brightness.light);
    await tester.pump(const Duration(seconds: 2));
  });
}
