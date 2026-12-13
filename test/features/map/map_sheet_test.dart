import 'package:biclou/app/app.dart';
import 'package:biclou/core/geo.dart';
import 'package:biclou/core/kv_store.dart';
import 'package:biclou/core/pref_keys.dart';
import 'package:biclou/data/stations/bike.dart';
import 'package:biclou/state/stations.dart';
import 'package:biclou/ui/widgets/chips.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/ride_builders.dart';
import '../../support/builders.dart';
import '../../support/fake_http.dart';
import '../../support/fakes.dart';

/// The map's sheet: a station framed a little above the middle of the
/// screen, clear of the bars and of the sheet; a compact resting sheet that
/// ends on the row unfolding the bikes; the tile credit on the sheet's edge.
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

  Map<String, Object?> stationAt(int number, String name, LatLng at, {int bikes = 3}) => {
    ...base,
    'id': 'id-$number',
    'number': number,
    'name': name,
    'location': {'latitude': at.latitude, 'longitude': at.longitude},
    'availabilities': {
      'main': {
        'stands': 5,
        'bikes': {'mechanical': bikes, 'electrical': 0},
      },
      'overflow': {
        'stands': 0,
        'bikes': {'mechanical': 0, 'electrical': 0},
      },
    },
  };

  /// A 390 × 844 pt phone.
  const screenHeight = 844.0;

  Future<void> pumpMap(WidgetTester tester, {List<Bike> bikes = const []}) async {
    tester.view
      ..physicalSize = const Size(1170, 2532)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...testOverrides(
            prefs: MemoryKeyValueStore({PrefKeys.city: 'toulouse'}),
            location: FakeLocationSource(
              fixes: [UserLocation(capitole, accuracy: 5, at: DateTime.utc(2026, 12, 12))],
            ),
            stationsApi: FakeStationsApi(
              contracts: contracts,
              stations: [
                stationAt(1, '00001 - PRES DE MOI', east(capitole, 60)),
                // High on the screen, just under the bars.
                stationAt(2, '00002 - EN HAUT', north(capitole, 420)),
                // Below that one once it is chosen, above the sheet.
                stationAt(3, '00003 - ENTRE LES DEUX', north(east(capitole, 150), 250)),
              ],
            ),
          ),
          stationBikesProvider.overrideWith((ref, _) async => bikes),
        ],
        retry: (_, _) => null,
        child: const BiclouApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  MapCamera camera(WidgetTester tester) =>
      tester.widget<FlutterMap>(find.byType(FlutterMap)).mapController!.camera;

  /// Where [at] shows, from the top of the screen.
  double screenY(WidgetTester tester, LatLng at) => camera(tester).latLngToScreenOffset(at).dy;

  double sheetTop(WidgetTester tester) => tester.getTopLeft(find.byKey(const Key('map.sheet'))).dy;

  /// The bottom of the map: the top of the tab bar.
  double mapBottom(WidgetTester tester) => tester.getBottomLeft(find.byType(FlutterMap)).dy;

  /// The bottom of what covers the top of the map: the filter pills.
  double barsBottom(WidgetTester tester) => tester.getBottomLeft(find.byType(FilterPill).first).dy;

  Future<void> choose(WidgetTester tester, int number) async {
    await tester.tap(find.byKey(ValueKey('b$number')));
    await tester.pumpAndSettle();
  }

  void expectFramed(WidgetTester tester, LatLng at) {
    final y = screenY(tester, at);
    expect(y / screenHeight, inInclusiveRange(0.42, 0.46));
    // The whole bubble, tail tip on the station, between the bars and the
    // sheet at rest.
    expect(y - 58, greaterThan(barsBottom(tester)));
    expect(y, lessThan(sheetTop(tester)));
  }

  testWidgets('a chosen station lands a little above the middle, in sight', (tester) async {
    await pumpMap(tester);
    final high = north(capitole, 420);
    expect(screenY(tester, high) / screenHeight, lessThan(0.35), reason: 'high on the screen');

    await choose(tester, 2);
    expectFramed(tester, high);
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('another station chosen with the sheet open is framed the same', (tester) async {
    await pumpMap(tester);
    await choose(tester, 2);
    final between = north(east(capitole, 150), 250);
    expect(screenY(tester, between) / screenHeight, greaterThan(0.5), reason: 'low on the screen');
    await choose(tester, 3);
    expectFramed(tester, between);
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('the resting sheet ends on the bikes row, which unfolds the list', (tester) async {
    await pumpMap(
      tester,
      bikes: [bike(101, station: 1, stand: 4), bike(102, station: 1, stand: 7)],
    );
    final row = find.byKey(const Key('map.bikes'));
    expect(find.text('2 vélos à la borne'), findsOneWidget);
    expect(find.text('Voir la liste'), findsOneWidget);
    // The row closes the sheet at rest, the bikes wait below it, out of
    // sight (the finder skips what the sheet's list keeps offstage).
    expect(mapBottom(tester) - tester.getBottomLeft(row).dy, inInclusiveRange(0, 8));
    expect(find.text('Vélo 101'), findsNothing);
    final rest = sheetTop(tester);
    final height = tester.getSize(row).height;

    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(find.text('Replier'), findsOneWidget);
    // Same height open or folded: the resting sheet is measured on it.
    expect(tester.getSize(row).height, height);
    expect(tester.getBottomLeft(find.text('Vélo 102')).dy, lessThan(mapBottom(tester)));
    expect(sheetTop(tester), lessThan(rest));

    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(find.text('Voir la liste'), findsOneWidget);
    expect(sheetTop(tester), closeTo(rest, 1));
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('the tile credit sits on the sheet and lists its sources', (tester) async {
    await pumpMap(tester);
    final credit = find.textContaining('OpenStreetMap');
    expect(credit, findsOneWidget);
    expect(sheetTop(tester) - tester.getBottomLeft(credit).dy, inInclusiveRange(0, 8));
    // Low on the screen, in the map's bottom-left corner.
    expect(tester.getBottomLeft(credit).dy / screenHeight, greaterThan(0.55));
    expect(tester.getBottomLeft(credit).dx, lessThan(24));

    await tester.tap(credit);
    await tester.pumpAndSettle();
    expect(find.text('Sources de la carte'), findsOneWidget);
    expect(
      find.text("Données © les contributeurs d'OpenStreetMap, sous licence ODbL"),
      findsOneWidget,
    );
    await tester.pump(const Duration(seconds: 2));
  });
}
