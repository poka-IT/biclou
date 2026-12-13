import 'dart:async';

import 'package:biclou/app/app.dart';
import 'package:biclou/core/geo.dart';
import 'package:biclou/core/kv_store.dart';
import 'package:biclou/core/pref_keys.dart';
import 'package:biclou/data/account/models/trip.dart';
import 'package:biclou/data/geo/place.dart';
import 'package:biclou/state/planner.dart';
import 'package:biclou/state/ride.dart';
import 'package:biclou/state/services.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/geo/fake_geocoder.dart';
import '../../support/builders.dart';
import '../../support/fake_http.dart';
import '../../support/fakes.dart';

/// A long press on the map: that point becomes the destination and the
/// route view opens at once, from the user's position.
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

  Map<String, Object?> stationAt(
    int number,
    String name,
    LatLng at, {
    int bikes = 0,
    int docks = 0,
  }) => {
    ...base,
    'id': 'id-$number',
    'number': number,
    'name': name,
    'location': {'latitude': at.latitude, 'longitude': at.longitude},
    'availabilities': {
      'main': {
        'stands': docks,
        'bikes': {'mechanical': bikes, 'electrical': 0},
      },
      'overflow': {
        'stands': 0,
        'bikes': {'mechanical': 0, 'electrical': 0},
      },
    },
  };

  /// The pressed point: north-west of the user, clear of the bars and the
  /// sheet on a phone-sized screen.
  final target = north(east(capitole, -250), 350);

  late FakeGeocoder geocoder;
  late List<MethodCall> platformCalls;

  setUp(() {
    geocoder = FakeGeocoder();
    platformCalls = [];
  });

  Future<ProviderContainer> pumpMap(
    WidgetTester tester, {
    bool riding = false,
    FakeLocationSource? location,
  }) async {
    tester.view
      ..physicalSize = const Size(1170, 2532)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (
      call,
    ) async {
      platformCalls.add(call);
      return null;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...testOverrides(
            prefs: MemoryKeyValueStore({PrefKeys.city: 'toulouse'}),
            location:
                location ??
                FakeLocationSource(
                  fixes: [UserLocation(capitole, accuracy: 5, at: DateTime.utc(2026, 12, 12))],
                ),
            stationsApi: FakeStationsApi(
              contracts: contracts,
              stations: [
                stationAt(1, '00001 - PRES DE MOI', east(capitole, 60), bikes: 4),
                stationAt(2, '00002 - PRES DU POINT', north(target, 150), docks: 6),
                stationAt(3, '00003 - LIBRE PRES DE MOI', north(capitole, -300), docks: 4),
              ],
            ),
          ),
          geocoderProvider.overrideWithValue(geocoder),
          currentRideProvider.overrideWith(
            (ref) async => riding ? const OngoingTrip(id: 't1', bikeNumber: 42) : null,
          ),
        ],
        retry: (_, _) => null,
        child: const BiclouApp(),
      ),
    );
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(tester.element(find.byType(BiclouApp)));
  }

  /// Where [at] shows on the screen (the map fills it).
  Offset onScreen(WidgetTester tester, LatLng at) => tester
      .widget<FlutterMap>(find.byType(FlutterMap))
      .mapController!
      .camera
      .latLngToScreenOffset(at);

  bool ticked() => platformCalls.any((c) => c.method == 'HapticFeedback.vibrate');

  testWidgets('opens the route view to the pressed point, from my position', (tester) async {
    geocoder.reversePending = Completer();
    final c = await pumpMap(tester);

    await tester.longPressAt(onScreen(tester, target));
    await tester.pump();
    expect(ticked(), isTrue);
    expect(find.byKey(const Key('map.pressed')), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.text('PRENDRE UN VÉLO'), findsOneWidget);
    expect(find.text('DÉPOSER LE VÉLO'), findsOneWidget);
    // Named at once after the nearest station, without waiting for the
    // geocoder.
    expect(find.text('Point sur la carte · près de Pres du Point'), findsOneWidget);

    final ready = c.read(tripPlanProvider('toulouse')) as PlanReady;
    expect(ready.fromHere, isTrue);
    expect(ready.from, capitole);
    expect(metresBetween(ready.to, target), lessThan(5));
    expect(ready.plan.departure!.station.number, 1);
    expect(ready.plan.arrival!.station.number, 2);
    expect(geocoder.reverses.single, ready.to);

    // The address arrives later and renames the destination in place.
    geocoder.reversePending!.complete([
      Place(label: '4 Quai de la Daurade', position: north(target, 20), kind: PlaceKind.address),
    ]);
    await tester.pumpAndSettle();
    expect(find.text('4 Quai de la Daurade'), findsOneWidget);
    expect(find.text('PRENDRE UN VÉLO'), findsOneWidget);

    // Back on the map, the pin goes with the route view.
    await tester.tap(find.byTooltip('Retour'));
    await tester.pumpAndSettle();
    expect(find.text('PRENDRE UN VÉLO'), findsNothing);
    expect(find.byKey(const Key('map.pressed')), findsNothing);
    // Not a recent destination: no trip started.
    expect(c.read(recentPlacesProvider), isEmpty);
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('without a position, the route view asks for it, as from the search', (tester) async {
    await pumpMap(tester, location: FakeLocationSource(refusal: StateError('denied')));
    await tester.longPressAt(onScreen(tester, target));
    await tester.pumpAndSettle();
    expect(find.text('Activer la localisation'), findsOneWidget);
    expect(find.text('PRENDRE UN VÉLO'), findsNothing);
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('riding: shows the station with a free dock nearest to the point', (tester) async {
    await pumpMap(tester, riding: true);
    // The sheet points to the free dock nearest to the rider.
    expect(find.text('Où déposer le vélo'), findsOneWidget);
    expect(find.textContaining(RegExp('libre pres de moi', caseSensitive: false)), findsWidgets);
    expect(find.textContaining(RegExp('pres du point', caseSensitive: false)), findsNothing);

    // The camera follows the rider closer in: frame the point as off a ride.
    tester.widget<FlutterMap>(find.byType(FlutterMap)).mapController!.move(capitole, 15);
    await tester.pump();
    await tester.longPressAt(onScreen(tester, target));
    await tester.pumpAndSettle();
    expect(ticked(), isTrue);
    // The station replaces the docking panel in the sheet.
    expect(find.text('Où déposer le vélo'), findsNothing);
    expect(find.textContaining(RegExp('pres du point', caseSensitive: false)), findsWidgets);
    expect(find.text('PRENDRE UN VÉLO'), findsNothing);
    expect(geocoder.reverses, isEmpty);
    await tester.pump(const Duration(seconds: 2));
  });
}
