import 'package:biclou/app/app.dart';
import 'package:biclou/app/router.dart';
import 'package:biclou/core/kv_store.dart';
import 'package:biclou/core/pref_keys.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../support/fakes.dart';

/// The whole app boots on in-memory fakes: no plugin, no network.
void main() {
  setUpAll(() => initializeDateFormatting('fr'));

  final contracts = [
    {
      'id': 1,
      'name': 'toulouse',
      'commercialName': 'vélôToulouse',
      'geoPosition': {'latitude': '43.6045', 'longitude': '1.444'},
    },
    {
      'id': 2,
      'name': 'lyon',
      'commercialName': "Vélo'v",
      'geoPosition': {'latitude': '45.764', 'longitude': '4.8357'},
    },
    {'id': 3, 'name': 'jcdecauxbike', 'commercialName': 'JCDecaux Bike'},
  ];

  testWidgets('first launch asks for the city, public contracts only', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: testOverrides(stationsApi: FakeStationsApi(contracts: contracts)),
        retry: (_, _) => null,
        child: const BiclouApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('vélôToulouse'), findsOneWidget);
    expect(find.text("Vélo'v"), findsOneWidget);
    expect(find.text('JCDecaux Bike'), findsNothing);
    await _flushLog(tester);
  });

  testWidgets('choosing a city persists it', (tester) async {
    final prefs = MemoryKeyValueStore();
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
    await tester.pumpAndSettle();
    await tester.tap(find.text('vélôToulouse'));
    await tester.pump();
    expect(prefs.getString(PrefKeys.city), 'toulouse');
    await _flushLog(tester);
  });

  testWidgets('the root location shows the map', (tester) async {
    // The ride screens leave with `go('/')` (ride_screen.dart,
    // ride_end_screen.dart, unlock_screen.dart).
    await tester.pumpWidget(
      ProviderScope(
        overrides: testOverrides(
          prefs: MemoryKeyValueStore({PrefKeys.city: 'toulouse'}),
          stationsApi: FakeStationsApi(contracts: contracts),
        ),
        retry: (_, _) => null,
        child: const BiclouApp(),
      ),
    );
    await tester.pump();
    final router = ProviderScope.containerOf(tester.element(find.byType(BiclouApp)))
        .read(routerProvider);
    router.go('/activity');
    await tester.pump();
    router.go('/');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(router.routerDelegate.currentConfiguration.uri.path, '/map');
    await _flushLog(tester);
  });
}

/// Lets the log's one-second flush timer fire, so no timer outlives the
/// test.
Future<void> _flushLog(WidgetTester tester) => tester.pump(const Duration(seconds: 2));
