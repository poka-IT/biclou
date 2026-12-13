import 'package:biclou/app/app.dart';
import 'package:biclou/app/router.dart';
import 'package:biclou/core/geo.dart';
import 'package:biclou/core/kv_store.dart';
import 'package:biclou/core/pref_keys.dart';
import 'package:biclou/features/map/map_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:latlong2/latlong.dart';

import '../../support/builders.dart';
import '../../support/fake_http.dart';
import '../../support/fakes.dart';

/// `/map?station=N` opens the map on a station: from a bookmark, a link.
void main() {
  setUpAll(() => initializeDateFormatting('fr'));

  const contracts = [
    {
      'id': 1,
      'name': 'toulouse',
      'commercialName': 'vélôToulouse',
      'geoPosition': {'latitude': '43.6045', 'longitude': '1.444'},
    },
  ];

  final base = ((readFixtureJson('stations/stations_toulouse.json')! as List).first as Map)
      .cast<String, Object?>();

  Map<String, Object?> stationAt(int number, String name, LatLng at) => {
    ...base,
    'id': 'id-$number',
    'number': number,
    'name': name,
    'location': {'latitude': at.latitude, 'longitude': at.longitude},
  };

  Future<GoRouter> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: testOverrides(
          prefs: MemoryKeyValueStore({PrefKeys.city: 'toulouse'}),
          location: FakeLocationSource(
            fixes: [UserLocation(capitole, accuracy: 5, at: DateTime.utc(2026, 12, 12))],
          ),
          stationsApi: FakeStationsApi(
            contracts: contracts,
            stations: [
              stationAt(1, '00001 - PRES DU CAPITOLE', east(capitole, 50)),
              stationAt(2, '00002 - AU LOIN', north(capitole, 2500)),
            ],
          ),
        ),
        retry: (_, _) => null,
        child: const BiclouApp(),
      ),
    );
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(tester.element(find.byType(BiclouApp))).read(routerProvider);
  }

  testWidgets('shows the station of the link, then forgets the link', (tester) async {
    final router = await pumpApp(tester);
    expect(find.text('Station la plus proche'), findsOneWidget);

    router.go('/map?station=2');
    await tester.pumpAndSettle();
    expect(find.text('Station sélectionnée'), findsOneWidget);
    expect(find.textContaining(RegExp('au loin', caseSensitive: false)), findsWidgets);
    expect(router.routerDelegate.currentConfiguration.uri.toString(), '/map');
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('the same link again shows the station again', (tester) async {
    final router = await pumpApp(tester);
    router.go('/map?station=2');
    await tester.pumpAndSettle();
    // What a tap on the map does.
    ProviderScope.containerOf(tester.element(find.byType(BiclouApp)))
        .read(selectedStationProvider.notifier)
        .select(null);
    await tester.pumpAndSettle();
    expect(find.text('Station sélectionnée'), findsNothing);

    router.go('/map?station=2');
    await tester.pumpAndSettle();
    expect(find.text('Station sélectionnée'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('from another tab: the map comes in front on the station', (tester) async {
    final router = await pumpApp(tester);
    router.go('/account');
    await tester.pumpAndSettle();
    expect(find.text('Station la plus proche'), findsNothing);

    router.go('/map?station=2');
    await tester.pumpAndSettle();
    expect(find.text('Station sélectionnée'), findsOneWidget);
    expect(router.routerDelegate.currentConfiguration.uri.toString(), '/map');
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('an unknown station leaves the map as it is', (tester) async {
    final router = await pumpApp(tester);
    router.go('/map?station=999');
    await tester.pumpAndSettle();
    expect(find.text('Station la plus proche'), findsOneWidget);
    expect(router.routerDelegate.currentConfiguration.uri.toString(), '/map');
    await tester.pump(const Duration(seconds: 2));
  });
}
