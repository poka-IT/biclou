import 'package:biclou/app/app.dart';
import 'package:biclou/core/geo.dart';
import 'package:biclou/core/kv_store.dart';
import 'package:biclou/core/pref_keys.dart';
import 'package:biclou/data/account/models/trip.dart';
import 'package:biclou/state/ride.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:latlong2/latlong.dart';

import '../../support/builders.dart';
import '../../support/fake_http.dart';
import '../../support/fakes.dart';

/// The map during a ride: docks on the pins, the closest station pinned in
/// the sheet with its free docks, and the closest one that takes the bike.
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

  Map<String, Object?> stationAt(int number, String name, LatLng at, {required int docks}) => {
    ...base,
    'id': 'id-$number',
    'number': number,
    'name': name,
    'location': {'latitude': at.latitude, 'longitude': at.longitude},
    'availabilities': {
      'main': {
        'stands': docks,
        'bikes': {'mechanical': 3, 'electrical': 0},
      },
      'overflow': {
        'stands': 0,
        'bikes': {'mechanical': 0, 'electrical': 0},
      },
    },
  };

  Future<void> pumpMap(
    WidgetTester tester, {
    required bool riding,
    List<Map<String, Object?>>? stations,
    FakeScreenWake? screen,
  }) async {
    final prefs = MemoryKeyValueStore();
    await prefs.setString(PrefKeys.city, 'toulouse');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...testOverrides(
            prefs: prefs,
            screen: screen,
            location: FakeLocationSource(
              fixes: [UserLocation(capitole, accuracy: 5, at: DateTime.utc(2026, 12, 12))],
            ),
            stationsApi: FakeStationsApi(
              contracts: contracts,
              stations:
                  stations ??
                  [
                    stationAt(1, '00001 - PLACE PLEINE', east(capitole, 60), docks: 0),
                    stationAt(2, '00002 - PLACE LIBRE', north(capitole, 300), docks: 6),
                  ],
            ),
          ),
          currentRideProvider.overrideWith(
            (ref) async => riding ? const OngoingTrip(id: 't1', bikeNumber: 42) : null,
          ),
        ],
        retry: (_, _) => null,
        child: const BiclouApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('riding: where to dock, the full closest station and the next free one', (
    tester,
  ) async {
    await pumpMap(
      tester,
      riding: true,
      stations: [
        stationAt(1, '00001 - PLACE PLEINE', east(capitole, 200), docks: 0),
        stationAt(2, '00002 - PLACE LIBRE', north(capitole, 300), docks: 6),
      ],
    );

    expect(find.text('Où déposer le vélo'), findsOneWidget);
    expect(find.text('STATION LA PLUS PROCHE'), findsOneWidget);
    expect(find.textContaining(RegExp('pleine', caseSensitive: false)), findsWidgets);
    expect(find.text('Complète'), findsOneWidget);
    expect(find.text('LA PLUS PROCHE AVEC UNE PLACE'), findsOneWidget);
    expect(find.textContaining(RegExp('libre', caseSensitive: false)), findsWidgets);
    expect(
      find.text('Électriques'),
      findsNothing,
      reason: 'no filter to pick: the pins show docks',
    );
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('arriving at a full station: says so, and where else to go', (tester) async {
    await pumpMap(tester, riding: true);

    expect(find.text('VOUS ARRIVEZ'), findsOneWidget);
    expect(find.text('Complète'), findsOneWidget);
    expect(find.text('LA PLUS PROCHE AVEC UNE PLACE'), findsOneWidget);
    expect(find.textContaining('voyant vert fixe'), findsNothing, reason: 'not the place to dock');
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('arriving at a station with a free dock: how to end the ride', (tester) async {
    await pumpMap(
      tester,
      riding: true,
      stations: [stationAt(1, '00001 - PLACE LIBRE', east(capitole, 60), docks: 4)],
    );

    expect(find.text('VOUS ARRIVEZ'), findsOneWidget);
    expect(find.textContaining('voyant vert fixe'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('riding keeps the screen on', (tester) async {
    final screen = FakeScreenWake();
    await pumpMap(tester, riding: true, screen: screen);
    expect(screen.on, isTrue);
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('not riding: the usual sheet and filters', (tester) async {
    final screen = FakeScreenWake();
    await pumpMap(tester, riding: false, screen: screen);

    expect(find.text('Où déposer le vélo'), findsNothing);
    expect(find.text('Électriques'), findsOneWidget);
    expect(screen.calls, isEmpty);
    await tester.pump(const Duration(seconds: 2));
  });
}
