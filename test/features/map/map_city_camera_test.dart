import 'package:biclou/app/app.dart';
import 'package:biclou/core/geo.dart';
import 'package:biclou/core/kv_store.dart';
import 'package:biclou/core/pref_keys.dart';
import 'package:biclou/state/stations.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/builders.dart';
import '../../support/fake_http.dart';
import '../../support/fakes.dart';

/// Where the map opens when the app starts in a city before the list of
/// cities is known. Seen 2026-12-13: restarted on Mulhouse from Toulouse,
/// the map opened on the user's street in Toulouse, where Mulhouse has no
/// station.
void main() {
  setUpAll(() => initializeDateFormatting('fr'));

  const dublin = LatLng(53.3498, -6.2603);
  const contracts = [
    {
      'id': 2,
      'name': 'dublin',
      'commercialName': 'dublinbikes',
      'geoPosition': {'latitude': '53.3498', 'longitude': '-6.2603'},
    },
  ];

  final base = ((readFixtureJson('stations/stations_toulouse.json')! as List).first as Map)
      .cast<String, Object?>();

  Future<void> pumpMap(WidgetTester tester, {required LatLng here}) async {
    tester.view
      ..physicalSize = const Size(1170, 2532)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...testOverrides(
            prefs: MemoryKeyValueStore({
              PrefKeys.city: 'dublin',
              // Saved in Toulouse, the last time the map was open there.
              PrefKeys.lastPosition: '43.6045,1.444',
            }),
            location: FakeLocationSource(
              fixes: [UserLocation(here, accuracy: 5, at: DateTime.utc(2026, 12, 13))],
            ),
            stationsApi: FakeStationsApi(
              contracts: contracts,
              contractsDelay: const Duration(milliseconds: 400),
              stations: [
                {
                  ...base,
                  'id': 'id-1',
                  'number': 1,
                  'name': '00001 - DUBLIN',
                  'location': {
                    'latitude': east(dublin, 300).latitude,
                    'longitude': east(dublin, 300).longitude,
                  },
                },
              ],
            ),
          ),
          stationBikesProvider.overrideWith((ref, _) async => const []),
        ],
        retry: (_, _) => null,
        child: const BiclouApp(),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  LatLng center(WidgetTester tester) =>
      tester.widget<FlutterMap>(find.byType(FlutterMap)).mapController!.camera.center;

  testWidgets('from far away, the map opens on the city once it is known', (tester) async {
    await pumpMap(tester, here: capitole);
    expect(metresBetween(center(tester), dublin), lessThan(1000));
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('in the city, the map still opens on the user', (tester) async {
    final here = north(dublin, 2000);
    await pumpMap(tester, here: here);
    expect(metresBetween(center(tester), here), lessThan(100));
    await tester.pump(const Duration(seconds: 2));
  });
}
