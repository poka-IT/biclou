import 'package:biclou/app/app.dart';
import 'package:biclou/core/geo.dart';
import 'package:biclou/core/kv_store.dart';
import 'package:biclou/core/pref_keys.dart';
import 'package:biclou/data/account/models/rewards.dart';
import 'package:biclou/data/stations/bike.dart';
import 'package:biclou/state/ride.dart';
import 'package:biclou/state/stations.dart';
import 'package:biclou/ui/widgets/chips.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:latlong2/latlong.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/ride_builders.dart';
import '../../support/builders.dart';
import '../../support/fake_http.dart';
import '../../support/fakes.dart';
import '../../support/fonts.dart';

/// The map's sheet: a station framed a little above the middle of the
/// screen, clear of the bars and of the sheet; a compact resting sheet that
/// ends on the row unfolding the bikes; the tile credit on the sheet's edge.
void main() {
  setUpAll(() async {
    await initializeDateFormatting('fr');
    // Text measured as on a phone: whether a line fits is part of the test.
    await loadAppFonts();
  });

  // Bookings on, as at Toulouse: "Réserver" stands beside "Libérer".
  const contracts = [
    {
      'id': 1,
      'name': 'toulouse',
      'commercialName': 'vélôToulouse',
      'geoPosition': {'latitude': '43.6045', 'longitude': '1.444'},
      'features': [
        {
          'name': 'bike.booking.duration',
          'active': true,
          'parameter': {'name': 'bike.booking.duration', 'value': '900'},
        },
      ],
    },
  ];
  const rules = RewardsConfiguration([
    RewardRule(
      name: RewardRuleName.bikeBooking,
      rawName: 'BIKE_BOOKING',
      enabled: true,
      reward: 10,
    ),
  ]);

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

  Future<void> pumpMap(
    WidgetTester tester, {
    List<Bike> bikes = const [],
    LatLng? here,
    List<Map<String, Object?>>? stations,
    Size physicalSize = const Size(1170, 2532),
    double pixelRatio = 3,
  }) async {
    tester.view
      ..physicalSize = physicalSize
      ..devicePixelRatio = pixelRatio;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...testOverrides(
            prefs: MemoryKeyValueStore({PrefKeys.city: 'toulouse'}),
            location: FakeLocationSource(
              fixes: [UserLocation(here ?? capitole, accuracy: 5, at: DateTime.utc(2026, 12, 12))],
            ),
            stationsApi: FakeStationsApi(
              contracts: contracts,
              stations:
                  stations ??
                  [
                    stationAt(1, '00001 - PRES DE MOI', east(capitole, 60)),
                    // High on the screen, just under the bars.
                    stationAt(2, '00002 - EN HAUT', north(capitole, 420)),
                    // Below that one once it is chosen, above the sheet.
                    stationAt(3, '00003 - ENTRE LES DEUX', north(east(capitole, 150), 250)),
                  ],
            ),
          ),
          stationBikesProvider.overrideWith((ref, _) async => bikes),
          rideRewardsRulesProvider.overrideWith((ref, _) async => rules),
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
    // sight under the tab bar.
    expect(mapBottom(tester) - tester.getBottomLeft(row).dy, inInclusiveRange(0, 8));
    final firstBike = find.text('Vélo 101', skipOffstage: false);
    if (firstBike.evaluate().isNotEmpty) {
      expect(tester.getTopLeft(firstBike).dy, greaterThanOrEqualTo(mapBottom(tester)));
    }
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

  const subtitle = "Vélo au départ, place à l'arrivée";
  Finder searchBar() =>
      find.ancestor(of: find.text('Où allez-vous ?'), matching: find.byType(InkWell)).first;
  final release = find.ancestor(
    of: find.byIcon(LucideIcons.lockKeyholeOpen),
    matching: find.byWidgetPredicate((w) => w is FilledButton),
  );

  /// The release button's label, and whether it lost its end.
  (String, bool) releaseLabel(WidgetTester tester) {
    // The icon draws a RichText too, before the label.
    final text = find.descendant(of: release, matching: find.byType(RichText)).last;
    final paragraph = tester.renderObject<RenderParagraph>(text);
    return (paragraph.text.toPlainText(), paragraph.didExceedMaxLines);
  }

  testWidgets('a tall phone keeps the search bar on two lines, the notes at rest', (tester) async {
    await pumpMap(
      tester,
      stations: [
        {...stationAt(1, '00001 - PRES DE MOI', east(capitole, 60)), 'paymentTerminal': true},
      ],
    );
    expect(find.text(subtitle), findsOneWidget);
    expect(tester.getSize(find.byType(NavigationBar)).height, 68);
    expect(releaseLabel(tester), ('Libérer un vélo', false));
    expect(
      tester.getBottomLeft(find.text('Terminal carte bancaire')).dy,
      lessThan(tester.getTopLeft(release).dy),
    );
    await tester.pump(const Duration(seconds: 2));
  });

  group('a 360 × 640 pt phone (16:9, reported 2026-12-13)', () {
    const small = Size(720, 1280);

    testWidgets('the map keeps a third of the screen, the release button shows whole', (
      tester,
    ) async {
      await pumpMap(tester, physicalSize: small, pixelRatio: 2);
      // One line of search, a lower tab bar.
      expect(find.text(subtitle), findsNothing);
      expect(tester.getSize(searchBar()).height, lessThanOrEqualTo(48));
      expect(tester.getSize(find.byType(NavigationBar)).height, 56);
      // Between the filters and the resting sheet, a third of the screen.
      expect(sheetTop(tester) - barsBottom(tester), greaterThanOrEqualTo(640 / 3));
      // The main action whole above the tab bar, the bikes row under it.
      expect(tester.getBottomLeft(release).dy, lessThan(mapBottom(tester)));
      // Its label short rather than cut: 360 pt leave no room for the
      // whole of it beside "Y aller" and "Réserver".
      expect(releaseLabel(tester), ('Libérer', false));
      expect(
        mapBottom(tester) - tester.getBottomLeft(find.byKey(const Key('map.bikes'))).dy,
        inInclusiveRange(0, 8),
      );
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets('equipment notes wait in the unfolded sheet, state warnings stay', (tester) async {
      await pumpMap(
        tester,
        physicalSize: small,
        pixelRatio: 2,
        stations: [
          {
            ...stationAt(1, '00001 - PRES DE MOI', east(capitole, 60)),
            'paymentTerminal': true,
            'connected': false,
          },
        ],
      );
      // Not usable, so not the nearest: chosen on the map.
      await choose(tester, 1);
      // The station does not report: said at rest, beside the main action.
      expect(
        tester.getBottomLeft(find.textContaining('ors ligne')).dy,
        lessThan(tester.getTopLeft(release).dy),
      );
      final terminal = find.text('Terminal carte bancaire', skipOffstage: false);
      expect(tester.getTopLeft(terminal).dy, greaterThanOrEqualTo(mapBottom(tester)));

      await tester.tap(find.byKey(const Key('map.bikes')));
      await tester.pumpAndSettle();
      expect(tester.getBottomLeft(terminal).dy, lessThan(mapBottom(tester)));
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets('the screen grows (a foldable opened): the sheet still ends on the bikes row', (
      tester,
    ) async {
      await pumpMap(tester, physicalSize: small, pixelRatio: 2);
      final row = find.byKey(const Key('map.bikes'));
      expect(mapBottom(tester) - tester.getBottomLeft(row).dy, inInclusiveRange(0, 8));

      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      await tester.pumpAndSettle();
      expect(mapBottom(tester) - tester.getBottomLeft(row).dy, inInclusiveRange(0, 8));
      expect(tester.getBottomLeft(release).dy, lessThan(mapBottom(tester)));

      // Taller only: the sheet's content keeps its height, the view grows.
      tester.view.physicalSize = const Size(1170, 3000);
      await tester.pumpAndSettle();
      expect(mapBottom(tester) - tester.getBottomLeft(row).dy, inInclusiveRange(0, 8));

      tester.view.physicalSize = small;
      tester.view.devicePixelRatio = 2;
      await tester.pumpAndSettle();
      expect(mapBottom(tester) - tester.getBottomLeft(row).dy, inInclusiveRange(0, 8));
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets('every control stays at least 44 pt high', (tester) async {
      await pumpMap(tester, physicalSize: small, pixelRatio: 2);
      expect(tester.getSize(searchBar()).height, greaterThanOrEqualTo(44));
      for (final pill in tester.widgetList(find.byType(FilterPill))) {
        expect(tester.getSize(find.byWidget(pill)).height, greaterThanOrEqualTo(44));
      }
      for (final fab in tester.widgetList(find.byType(MapFab))) {
        expect(tester.getSize(find.byWidget(fab)).height, greaterThanOrEqualTo(44));
      }
      expect(tester.getSize(find.byKey(const Key('map.bikes'))).height, greaterThanOrEqualTo(44));
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets('a filter answers a tap on the edge of its touch area', (tester) async {
      await pumpMap(tester, physicalSize: small, pixelRatio: 2);
      final electric = find.widgetWithText(FilterPill, 'Électriques');
      final top = tester.getTopLeft(electric);
      await tester.tapAt(top + Offset(tester.getSize(electric).width / 2, 1));
      await tester.pumpAndSettle();
      expect(tester.widget<FilterPill>(electric).selected, isTrue);
      await tester.pump(const Duration(seconds: 2));
    });
  });

  testWidgets('far from every station: no nearest one, a hint instead', (tester) async {
    // Dublin seen from Toulouse.
    await pumpMap(tester, here: east(capitole, 30000));
    expect(find.text('STATION LA PLUS PROCHE'), findsNothing);
    expect(find.text('Aucune station utilisable près de vous'), findsOneWidget);
    expect(find.text('Recherche de votre position…'), findsNothing);
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('a network with no station in service says so', (tester) async {
    await pumpMap(
      tester,
      stations: [
        for (var i = 1; i <= 3; i++)
          {...stationAt(i, '0000$i - FERMEE', east(capitole, 60.0 * i)), 'open': false},
      ],
    );
    expect(find.text('Aucune station en service sur le réseau vélôToulouse.'), findsOneWidget);
    expect(find.text('Aucune station utilisable près de vous'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
  });
}
