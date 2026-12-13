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

  testWidgets('Vélo présélectionné: the choice applies at once, is kept and shown on its row', (
    tester,
  ) async {
    final prefs = MemoryKeyValueStore({PrefKeys.city: 'toulouse'});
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
    expect(find.text('Indifférent'), findsOneWidget);

    for (final (choice, label) in [('electric', 'Électrique'), ('mechanical', 'Mécanique')]) {
      await tester.tap(find.byKey(const Key('settings.bike')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(Key('settings.bike.$choice')));
      await tester.pumpAndSettle();
      expect(prefs.getString(PrefKeys.preferredBike), choice);
      expect(
        find.text(label),
        findsOneWidget,
        reason: 'the row shows the choice, the sheet is closed',
      );
    }
    await tester.pump(const Duration(seconds: 2));
  });
}
