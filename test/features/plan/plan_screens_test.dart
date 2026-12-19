import 'dart:convert';

import 'package:biclou/core/error/failure.dart';
import 'package:biclou/core/geo.dart';
import 'package:biclou/core/kv_store.dart';
import 'package:biclou/core/pref_keys.dart';
import 'package:biclou/data/contract/contract.dart';
import 'package:biclou/data/geo/place.dart';
import 'package:biclou/data/geo/street_router.dart';
import 'package:biclou/data/stations/station.dart';
import 'package:biclou/domain/stations_view.dart';
import 'package:biclou/features/plan/routes.dart';
import 'package:biclou/l10n/generated/app_localizations.dart';
import 'package:biclou/state/account_bookmarks.dart';
import 'package:biclou/state/city.dart';
import 'package:biclou/state/plan.dart';
import 'package:biclou/state/planner.dart';
import 'package:biclou/state/services.dart';
import 'package:biclou/state/stations.dart';
import 'package:biclou/ui/theme/theme.dart';
import 'package:clock/clock.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/geo/fake_geocoder.dart';
import '../../support/builders.dart';
import '../../support/fakes.dart';

const _contract = 'toulouse';

const _toulouse = Contract(
  id: 10001,
  name: _contract,
  commercialName: 'vélôToulouse',
  url: 'https://velotoulouse.tisseo.fr/',
  currency: 'EUR',
  timezone: 'Europe/Paris',
  languages: ['fr'],
  center: capitole,
  inMaintenance: false,
  features: {},
);

const _theatre = Place(
  label: 'Théâtre du Capitole',
  detail: "Rue du Poids de l'Huile, Toulouse",
  position: capitole,
  kind: PlaceKind.poi,
);

/// The user, 2 km west of the Capitole.
final _here = east(capitole, -2000);

Station _named(
  int number,
  String name,
  LatLng at, {
  int mechanical = 0,
  int electrical = 0,
  int docks = 0,
}) {
  final s = station(number, at: at, mechanical: mechanical, electrical: electrical, docks: docks);
  return Station(
    id: s.id,
    number: number,
    rawName: '$number - ${name.toUpperCase()}',
    name: name,
    address: 'Rue $number',
    position: at,
    open: true,
    connected: true,
    maintenance: false,
    active: true,
    bonus: false,
    hasOverflow: false,
    paymentTerminal: false,
    capacity: s.capacity,
    overflowCapacity: 0,
    main: s.main,
    overflow: s.overflow,
    lastReport: null,
    renting: true,
    returning: true,
  );
}

StationsView _view(List<Station> stations) =>
    StationsView(stations: stations, dataAt: clock.now(), fromCache: false, liveOk: true);

void main() {
  setUpAll(() => initializeDateFormatting('fr'));

  late FakeGeocoder geocoder;
  late MemoryKeyValueStore prefs;

  setUp(() {
    geocoder = FakeGeocoder();
    prefs = MemoryKeyValueStore({PrefKeys.city: _contract});
  });

  Future<ProviderContainer> pumpApp(
    WidgetTester tester, {
    required List<Station> stations,
    String initial = '/plan',
    StreetRouter? router,
    List<int>? bookmarks,
  }) async {
    // A tall phone, so that a whole trip fits without scrolling.
    tester.view
      ..physicalSize = const Size(1170, 3600)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    // The log flushes on a one-second timer: let it fire before the end.
    addTearDown(() => tester.pump(const Duration(seconds: 2)));
    final goRouter = GoRouter(
      initialLocation: initial,
      routes: [
        GoRoute(
          path: '/map',
          builder: (_, _) => const Scaffold(body: Text('carte')),
        ),
        GoRoute(
          path: '/unlock/:station',
          builder: (_, state) => Scaffold(body: Text('location ${state.uri}')),
        ),
        ...planRoutes,
      ],
    );
    addTearDown(goRouter.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...testOverrides(
            prefs: prefs,
            router: router,
            location: FakeLocationSource(
              fixes: [UserLocation(_here, accuracy: 8, at: clock.now())],
            ),
          ),
          geocoderProvider.overrideWithValue(geocoder),
          currentContractProvider.overrideWithValue(_toulouse),
          stationsProvider(_contract).overrideWithValue(_view(stations)),
          if (bookmarks != null)
            stationBookmarksProvider.overrideWith(() => _FakeBookmarks(bookmarks)),
        ],
        retry: (_, _) => null,
        child: MaterialApp.router(
          routerConfig: goRouter,
          theme: buildTheme(),
          locale: const Locale('fr'),
          supportedLocales: L10n.supportedLocales,
          localizationsDelegates: const [
            L10n.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    return ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));
  }

  /// Lets the debounce and a page transition run.
  Future<void> settle(WidgetTester tester) async {
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 500));
  }

  final bikeTrip = [
    _named(1, 'Arcole', east(_here, 100), mechanical: 5),
    _named(2, 'Capitole', east(capitole, 60), docks: 6),
    _named(3, 'Esquirol', east(capitole, 300), docks: 12),
    _named(4, 'Compans', east(_here, 250), mechanical: 2, electrical: 1),
  ];

  group('Où allez-vous ?', () {
    testWidgets('stations match at once, places after a pause, and the trip follows', (
      tester,
    ) async {
      geocoder.results = [_theatre];
      await pumpApp(tester, stations: bikeTrip);
      // Arcole is 100 m from the user: named from memory, no network.
      expect(find.text('Ma position · près de Arcole'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'capitole');
      await tester.pump();
      expect(find.text('STATIONS'), findsOneWidget);
      expect(find.text('Capitole'), findsOneWidget);
      expect(find.text('Théâtre du Capitole'), findsNothing);

      await settle(tester);
      expect(geocoder.searches.single.query, 'capitole');
      // The city centre, never the user's position.
      expect(geocoder.searches.single.centre, _toulouse.center);
      expect(find.text('ADRESSES ET LIEUX'), findsOneWidget);
      expect(find.text('Théâtre du Capitole'), findsOneWidget);

      await tester.tap(find.text('Théâtre du Capitole'));
      await settle(tester);
      expect(find.text('PRENDRE UN VÉLO'), findsOneWidget);
      expect(find.text('Théâtre du Capitole'), findsOneWidget);
      expect(prefs.getString(PrefKeys.recentPlaces), contains('Théâtre du Capitole'));
    });

    testWidgets('no station within about 500 m: plain "Ma position"', (tester) async {
      await pumpApp(tester, stations: [_named(2, 'Capitole', east(capitole, 60), docks: 6)]);
      expect(find.text('Ma position'), findsOneWidget);
    });

    testWidgets('a search failure shows its reference', (tester) async {
      geocoder.failure = AppFailure(FailureKind.offline, ref: 'ABC234');
      await pumpApp(tester, stations: bikeTrip);
      await tester.enterText(find.byType(TextField), 'gare matabiau');
      await settle(tester);
      expect(find.text('Pas de connexion'), findsOneWidget);
      expect(find.text('Réf. ABC234'), findsOneWidget);
    });

    testWidgets('recents show while nothing is typed, and can be forgotten', (tester) async {
      prefs = MemoryKeyValueStore({
        PrefKeys.city: _contract,
        PrefKeys.recentPlaces: jsonEncode([_theatre.toJson()]),
      });
      await pumpApp(tester, stations: bikeTrip);
      expect(find.text('RÉCENTS'), findsOneWidget);
      expect(find.text('Théâtre du Capitole'), findsOneWidget);
      // The other way to a destination, with or without recents.
      const pressHint = "Ou appuyez longuement sur la carte, à l'endroit où vous allez.";
      expect(find.text(pressHint), findsOneWidget);
      await tester.tap(find.byTooltip('Retirer des récents'));
      await tester.pump();
      expect(find.text('Théâtre du Capitole'), findsNothing);
      expect(prefs.getString(PrefKeys.recentPlaces), '[]');
      expect(find.text(pressHint), findsOneWidget);
    });

    testWidgets('the origin can be another place, or my position again', (tester) async {
      geocoder.results = [_theatre];
      final c = await pumpApp(tester, stations: bikeTrip);
      await tester.tap(find.text('Ma position · près de Arcole'));
      await tester.pump();
      expect(find.text('Partir de ma position'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'theatre');
      await settle(tester);
      await tester.tap(find.text('Théâtre du Capitole'));
      await tester.pump();
      expect(c.read(plannerProvider).origin, _theatre);
      expect(c.read(plannerProvider).editing, PlannerField.destination);
      await tester.tap(find.text('Théâtre du Capitole'));
      await tester.pump();
      await tester.tap(find.text('Partir de ma position'));
      await tester.pump();
      expect(c.read(plannerProvider).origin, isNull);
    });

    testWidgets('favorite stations show on open and open the route on tap', (tester) async {
      await pumpApp(tester, stations: bikeTrip, bookmarks: const [3, 2]);
      expect(find.text('STATIONS FAVORITES'), findsOneWidget);
      expect(find.text('Esquirol'), findsOneWidget);
      expect(find.text('Capitole'), findsOneWidget);
      // EmptyState is hidden when favorites are present.
      expect(find.text('Où voulez-vous aller ?'), findsNothing);

      await tester.tap(find.byKey(const Key('plan.favorite.2')));
      await settle(tester);
      expect(find.text('PRENDRE UN VÉLO'), findsOneWidget);
      expect(find.text('Capitole'), findsAtLeastNWidgets(1));
    });

    testWidgets('a favorite station already in recents is not shown twice', (tester) async {
      final capitolePlace = Place(
        label: 'Capitole',
        detail: 'Rue 2',
        position: east(capitole, 60),
        kind: PlaceKind.station,
        station: 2,
      );
      prefs = MemoryKeyValueStore({
        PrefKeys.city: _contract,
        PrefKeys.recentPlaces: jsonEncode([capitolePlace.toJson(), _theatre.toJson()]),
      });
      await pumpApp(tester, stations: bikeTrip, bookmarks: const [2]);
      expect(find.text('STATIONS FAVORITES'), findsOneWidget);
      expect(find.text('RÉCENTS'), findsOneWidget);
      expect(find.text('Capitole'), findsOneWidget);
      expect(find.text('Théâtre du Capitole'), findsOneWidget);
    });

    testWidgets('favorite stations can also be picked as origin', (tester) async {
      final c = await pumpApp(tester, stations: bikeTrip, bookmarks: const [4]);
      await tester.tap(find.text('Ma position · près de Arcole'));
      await tester.pump();
      expect(find.text('STATIONS FAVORITES'), findsOneWidget);
      await tester.tap(find.byKey(const Key('plan.favorite.4')));
      await tester.pump();
      expect(c.read(plannerProvider).origin?.station, 4);
      expect(c.read(plannerProvider).editing, PlannerField.destination);
    });
  });

  group('Trajet conseillé', () {
    Future<ProviderContainer> openTrip(
      WidgetTester tester,
      List<Station> stations, {
      Place to = _theatre,
      StreetRouter? router,
    }) async {
      prefs = MemoryKeyValueStore({
        PrefKeys.city: _contract,
        PrefKeys.recentPlaces: jsonEncode([to.toJson()]),
      });
      final c = await pumpApp(tester, stations: stations, router: router);
      await tester.tap(find.text(to.label));
      await settle(tester);
      return c;
    }

    testWidgets('the nearest station at each end is chosen, and one button opens the rental', (
      tester,
    ) async {
      final c = await openTrip(tester, bikeTrip);
      expect(find.text('PRENDRE UN VÉLO'), findsOneWidget);
      expect(find.text('DÉPOSER LE VÉLO'), findsOneWidget);
      expect(find.text('Arcole'), findsOneWidget);
      // The other departures wait behind one line.
      expect(find.text('Compans'), findsNothing);
      await tester.tap(find.text('Une autre station proche'));
      await tester.pump();
      expect(find.text('Compans'), findsOneWidget);

      // Every arrival is listed, nearest first.
      expect(find.text('Capitole'), findsOneWidget);
      expect(find.text('Esquirol'), findsOneWidget);
      await tester.tap(find.text('Esquirol'));
      await tester.pump();
      expect(c.read(plannerProvider).arrivalPick, 3);

      await tester.tap(find.text('Choisir mon vélo'));
      await settle(tester);
      final active = c.read(activePlanControllerProvider)!;
      expect(find.text('location /unlock/1'), findsOneWidget);
      expect(active.arrivalStation, 3);
      expect(active.departureStation, 1);
      expect(active.destinationLabel, 'Théâtre du Capitole');
    });

    testWidgets('a group asks for a bike and a dock each, and the rental knows it', (tester) async {
      final c = await openTrip(tester, bikeTrip);
      await tester.tap(find.byTooltip('Un vélo de plus, pour un ami'));
      await tester.pump();
      expect(c.read(plannerProvider).riders, 2);
      await tester.tap(find.text('Choisir nos 2 vélos'));
      await settle(tester);
      expect(find.text('location /unlock/1?riders=2'), findsOneWidget);
      expect(c.read(activePlanControllerProvider)!.riders, 2);
    });

    testWidgets('a tight station says why', (tester) async {
      await openTrip(tester, [
        _named(1, 'Arcole', east(_here, 100), mechanical: 1),
        _named(2, 'Capitole', east(capitole, 60), docks: 6),
      ]);
      expect(find.byTooltip('Peu de vélos : ils peuvent être pris ou en panne'), findsOneWidget);
    });

    testWidgets('no dock near the destination is said plainly, and the trip cannot start', (
      tester,
    ) async {
      await openTrip(tester, [_named(1, 'Arcole', east(_here, 100), mechanical: 5)]);
      expect(find.text("Aucune place libre près de l'arrivée"), findsOneWidget);
      final go = tester.widget<ButtonStyleButton>(
        find.ancestor(
          of: find.text('Choisir mon vélo'),
          matching: find.bySubtype<ButtonStyleButton>(),
        ),
      );
      expect(go.onPressed, isNull);
    });

    testWidgets('walking is advised when it is as fast', (tester) async {
      final close = Place(label: 'Boulangerie', position: east(_here, 300), kind: PlaceKind.poi);
      await openTrip(tester, bikeTrip, to: close);
      expect(metresBetween(close.position, _here), closeTo(300, 2));
      expect(find.textContaining("À pied, c'est aussi rapide"), findsOneWidget);
    });

    testWidgets('the electric choice counts electric bikes only', (tester) async {
      final c = await openTrip(tester, bikeTrip);
      await tester.tap(find.bySemanticsLabel('Électrique'));
      await tester.pump();
      expect(c.read(plannerProvider).bike.name, 'electric');
      expect(find.text('Compans'), findsOneWidget);
      expect(find.text('électrique'), findsOneWidget);
    });

    testWidgets('the routes are asked along the streets, ride first', (tester) async {
      final router = FakeStreetRouter();
      await openTrip(tester, bikeTrip, router: router);
      expect(router.legs.map((l) => l.$3), [TravelMode.bike, TravelMode.foot, TravelMode.foot]);
    });
  });
}

class _FakeBookmarks extends StationBookmarks {
  _FakeBookmarks(this._ids);
  final List<int> _ids;

  @override
  Future<List<int>?> build() async => _ids;
}
