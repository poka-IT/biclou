import 'dart:async';
import 'dart:convert';

import 'package:biclou/core/error/failure.dart';
import 'package:biclou/core/geo.dart';
import 'package:biclou/core/kv_store.dart';
import 'package:biclou/core/pref_keys.dart';
import 'package:biclou/data/contract/contract.dart';
import 'package:biclou/data/geo/place.dart';
import 'package:biclou/data/stations/station.dart';
import 'package:biclou/domain/planner.dart';
import 'package:biclou/domain/stations_view.dart';
import 'package:biclou/state/city.dart';
import 'package:biclou/state/plan.dart';
import 'package:biclou/state/planner.dart';
import 'package:biclou/state/services.dart';
import 'package:biclou/state/stations.dart';
import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

import '../data/geo/fake_geocoder.dart';
import '../support/builders.dart';
import '../support/fakes.dart';

const _contract = 'toulouse';

/// Station data the test can change, standing in for the polled sources.
final class _View extends Notifier<StationsView> {
  @override
  StationsView build() => StationsView.empty;

  void set(List<Station> stations) =>
      state = StationsView(stations: stations, dataAt: clock.now(), fromCache: false, liveOk: true);
}

final _viewProvider = NotifierProvider<_View, StationsView>(_View.new);

const _toulouse = Contract(
  id: 10001,
  name: _contract,
  commercialName: 'vélôToulouse',
  url: 'https://velotoulouse.tisseo.fr/',
  currency: 'EUR',
  timezone: 'Europe/Paris',
  languages: ['fr'],
  center: LatLng(43.6045, 1.444),
  inMaintenance: false,
  features: {},
);

const _theatre = Place(
  label: 'Théâtre du Capitole',
  detail: "Rue du Poids de l'Huile, Toulouse",
  position: LatLng(43.6041, 1.4443),
  kind: PlaceKind.poi,
);

void main() {
  late FakeGeocoder geocoder;
  late MemoryKeyValueStore prefs;
  late ProviderContainer container;

  ProviderContainer make({List<UserLocation> fixes = const []}) {
    final c = testContainer(
      overrides: [
        ...testOverrides(
          prefs: prefs,
          location: FakeLocationSource(fixes: fixes),
        ),
        geocoderProvider.overrideWithValue(geocoder),
        currentContractProvider.overrideWithValue(_toulouse),
        stationsProvider(_contract).overrideWith((ref) => ref.watch(_viewProvider)),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  setUp(() {
    geocoder = FakeGeocoder();
    prefs = MemoryKeyValueStore();
    container = make();
  });

  Planner planner() => container.read(plannerProvider.notifier);

  group('geocoder provider', () {
    test('identifies the app by name and version only', () {
      final c = testContainer(overrides: testOverrides());
      addTearDown(c.dispose);
      expect(c.read(geocoderProvider).userAgent, 'Biclou/0.0.0');
    });
  });

  group('recent places', () {
    test('read from the preferences, most recent first', () {
      prefs = MemoryKeyValueStore({
        PrefKeys.recentPlaces: jsonEncode([_theatre.toJson()]),
      });
      container = make();
      expect(container.read(recentPlacesProvider).single.label, 'Théâtre du Capitole');
    });

    test('a chosen destination is remembered and saved', () async {
      container.listen(plannerProvider, (_, _) {});
      planner().choose(_theatre);
      await pumpEventQueue();
      expect(container.read(recentPlacesProvider).first.label, 'Théâtre du Capitole');
      expect(prefs.getString(PrefKeys.recentPlaces), contains('Théâtre du Capitole'));
    });

    test('a recent can be forgotten', () async {
      prefs = MemoryKeyValueStore({
        PrefKeys.recentPlaces: jsonEncode([_theatre.toJson()]),
      });
      container = make();
      await container.read(recentPlacesProvider.notifier).forget(_theatre);
      expect(container.read(recentPlacesProvider), isEmpty);
      expect(prefs.getString(PrefKeys.recentPlaces), '[]');
    });
  });

  group('place search', () {
    test('waits for the typing to pause, then asks once with the last text', () async {
      geocoder.results = [_theatre];
      container.listen(placeResultsProvider(_contract), (_, _) {});
      planner().setQuery('cap');
      await Future<void>.delayed(const Duration(milliseconds: 100));
      planner().setQuery('capit');
      await Future<void>.delayed(const Duration(milliseconds: 100));
      planner().setQuery('capitole');
      await Future<void>.delayed(searchDebounce + const Duration(milliseconds: 150));
      expect(geocoder.searches.map((s) => s.query), ['capitole']);
      expect(container.read(placeResultsProvider(_contract)).value, [_theatre]);
      expect(geocoder.searches.single.centre, _toulouse.center);
    });

    test('a newer query cancels the request in flight', () async {
      geocoder.pending = Completer();
      container.listen(placeResultsProvider(_contract), (_, _) {});
      planner().setQuery('capitole');
      await Future<void>.delayed(searchDebounce + const Duration(milliseconds: 50));
      expect(geocoder.searches, hasLength(1));
      planner().setQuery('capitole t');
      await pumpEventQueue();
      expect(geocoder.searches.first.cancel?.isCancelled, isTrue);
    });

    test('fewer than three letters ask nothing', () async {
      container.listen(placeResultsProvider(_contract), (_, _) {});
      planner().setQuery('ca');
      await Future<void>.delayed(searchDebounce + const Duration(milliseconds: 50));
      expect(geocoder.searches, isEmpty);
      expect(container.read(placeResultsProvider(_contract)).value, isEmpty);
    });

    test('the user position stays on the phone: the city centre is sent, '
        'the places are ordered nearest first locally', () async {
      final here = east(capitole, 3000);
      final far = Place(label: 'Loin', position: east(capitole, -4000), kind: PlaceKind.poi);
      final near = Place(label: 'Près', position: east(here, 200), kind: PlaceKind.poi);
      geocoder.results = [far, _theatre, near];
      container = make(fixes: [UserLocation(here, accuracy: 8, at: clock.now())]);
      container.listen(placeMatchesProvider(_contract), (_, _) {});
      await pumpEventQueue();
      planner().setQuery('capitole');
      await Future<void>.delayed(searchDebounce + const Duration(milliseconds: 50));
      expect(geocoder.searches.single.centre, _toulouse.center);
      expect(container.read(placeMatchesProvider(_contract)).value!.map((p) => p.label), [
        'Près',
        'Théâtre du Capitole',
        'Loin',
      ]);
    });

    test("without a position the geocoder's order is kept", () async {
      geocoder.results = [
        _theatre,
        Place(label: 'Loin', position: east(capitole, -4000), kind: PlaceKind.poi),
      ];
      container.listen(placeMatchesProvider(_contract), (_, _) {});
      planner().setQuery('capitole');
      await Future<void>.delayed(searchDebounce + const Duration(milliseconds: 50));
      expect(container.read(placeMatchesProvider(_contract)).value!.map((p) => p.label), [
        'Théâtre du Capitole',
        'Loin',
      ]);
    });

    test('stations match by name at once, without the network', () {
      container.read(_viewProvider.notifier).set([station(1, rawName: '1 - CAPITOLE'), station(2)]);
      container.listen(stationMatchesProvider(_contract), (_, _) {});
      planner().setQuery('station 2');
      expect(container.read(stationMatchesProvider(_contract)).map((s) => s.number), [2]);
      expect(geocoder.searches, isEmpty);
    });
  });

  group('planner', () {
    test('choosing the origin switches to the destination field', () {
      container.listen(plannerProvider, (_, _) {});
      planner().edit(PlannerField.origin);
      planner().setQuery('the');
      planner().choose(_theatre);
      final s = container.read(plannerProvider);
      expect(s.origin, _theatre);
      expect(s.destination, isNull);
      expect(s.editing, PlannerField.destination);
      expect(s.query, '');
      // An origin is not a destination: not remembered.
      expect(container.read(recentPlacesProvider), isEmpty);
    });

    test('swap exchanges two chosen places', () {
      container.listen(plannerProvider, (_, _) {});
      const other = Place(label: 'Gare', position: LatLng(43.61, 1.45), kind: PlaceKind.transit);
      planner()
        ..edit(PlannerField.origin)
        ..choose(other)
        ..choose(_theatre)
        ..swap();
      final s = container.read(plannerProvider);
      expect(s.origin, _theatre);
      expect(s.destination, other);
    });

    test('a new bike kind or destination forgets the picked stations', () {
      container.listen(plannerProvider, (_, _) {});
      planner()
        ..choose(_theatre)
        ..pickDeparture(3)
        ..pickArrival(4);
      expect(container.read(plannerProvider).departurePick, 3);
      planner().setBike(BikeChoice.electric);
      expect(container.read(plannerProvider).departurePick, isNull);
      expect(container.read(plannerProvider).arrivalPick, 4);
      planner().choose(_theatre);
      expect(container.read(plannerProvider).arrivalPick, isNull);
    });
  });

  group('a point pressed on the map', () {
    final pressed = east(capitole, 1000);
    final point = Place(
      label: 'Point sur la carte · près de Esquirol',
      position: pressed,
      kind: PlaceKind.point,
    );
    final daurade = Place(
      label: '4 Quai de la Daurade',
      detail: '31000 Toulouse',
      position: north(pressed, 25),
      kind: PlaceKind.address,
    );

    test('becomes the destination at once, from my position, and is not remembered', () async {
      container.listen(plannerProvider, (_, _) {});
      planner()
        ..edit(PlannerField.origin)
        ..choose(_theatre)
        ..pickDeparture(3)
        ..choosePoint(point);
      final s = container.read(plannerProvider);
      expect(s.origin, isNull);
      expect(s.destination, point);
      expect(s.editing, PlannerField.destination);
      expect(s.departurePick, isNull);
      expect(geocoder.reverses, [pressed]);
      await pumpEventQueue();
      expect(container.read(recentPlacesProvider), isEmpty);
    });

    test('takes the name of the nearby address when the geocoder answers', () async {
      geocoder.reversePending = Completer();
      container.listen(plannerProvider, (_, _) {});
      planner().choosePoint(point);
      expect(container.read(plannerProvider).destination!.label, point.label);

      geocoder.reversePending!.complete([daurade]);
      await pumpEventQueue();
      final named = container.read(plannerProvider).destination!;
      expect(named.label, '4 Quai de la Daurade');
      expect(named.detail, '31000 Toulouse');
      expect(named.position, pressed);
    });

    test('keeps its first name when the answer is too far or fails', () async {
      geocoder.reverseResults = [
        Place(label: 'Chemin du Turel', position: north(pressed, 400), kind: PlaceKind.street),
      ];
      container.listen(plannerProvider, (_, _) {});
      planner().choosePoint(point);
      await pumpEventQueue();
      expect(container.read(plannerProvider).destination, point);

      geocoder.reverseFailure = AppFailure(FailureKind.offline);
      planner().choosePoint(point);
      await pumpEventQueue();
      expect(container.read(plannerProvider).destination, point);
    });

    test('a late answer never replaces a destination chosen since', () async {
      geocoder.reversePending = Completer();
      container.listen(plannerProvider, (_, _) {});
      planner()
        ..choosePoint(point)
        ..choose(_theatre);
      geocoder.reversePending!.complete([daurade]);
      await pumpEventQueue();
      expect(container.read(plannerProvider).destination, _theatre);
    });

    test('is remembered once a trip to it starts, with its name', () async {
      final here = east(capitole, -2000);
      container = make(fixes: [UserLocation(here, accuracy: 8, at: clock.now())]);
      geocoder.reverseResults = [daurade];
      container.listen(tripPlanProvider(_contract), (_, _) {});
      container.read(_viewProvider.notifier).set([
        station(1, at: east(here, 100), mechanical: 4),
        station(2, at: east(pressed, 50), docks: 6),
      ]);
      container.read(plannerProvider.notifier).choosePoint(point);
      await pumpEventQueue();
      final ready = container.read(tripPlanProvider(_contract)) as PlanReady;
      expect(container.read(recentPlacesProvider), isEmpty);
      expect(container.read(plannerProvider.notifier).start(_contract, ready), isTrue);
      await pumpEventQueue();
      final recent = container.read(recentPlacesProvider).single;
      expect(recent.label, '4 Quai de la Daurade');
      expect(recent.position, pressed);
      expect(
        container.read(activePlanControllerProvider)!.destinationLabel,
        '4 Quai de la Daurade',
      );
    });
  });

  group('trip plan', () {
    final here = east(capitole, -2000);

    test('needs a destination first', () {
      container.listen(tripPlanProvider(_contract), (_, _) {});
      expect(container.read(tripPlanProvider(_contract)), isA<PlanNeedsDestination>());
    });

    test('waits for the position when leaving from it', () async {
      container.listen(tripPlanProvider(_contract), (_, _) {});
      container.read(_viewProvider.notifier).set([station(1, mechanical: 3)]);
      planner().choose(_theatre);
      expect(container.read(tripPlanProvider(_contract)), isA<PlanLocating>());
    });

    test('plans from the position, and again when the stations refresh', () async {
      container = make(fixes: [UserLocation(here, accuracy: 8, at: clock.now())]);
      container.listen(tripPlanProvider(_contract), (_, _) {});
      container.read(_viewProvider.notifier).set([
        station(1, at: east(here, 100), mechanical: 4),
        station(2, at: east(capitole, 50), docks: 6),
      ]);
      container.read(plannerProvider.notifier).choose(_theatre);
      await pumpEventQueue();
      final ready = container.read(tripPlanProvider(_contract));
      expect(ready, isA<PlanReady>());
      final plan = (ready as PlanReady).plan;
      expect(plan.departure!.station.number, 1);
      expect(plan.arrival!.station.number, 2);
      expect(ready.from, here);

      container.read(_viewProvider.notifier).set([
        station(1, at: east(here, 100), mechanical: 4),
        station(2, at: east(capitole, 50)),
        station(3, at: east(capitole, 150), docks: 2),
      ]);
      final again = container.read(tripPlanProvider(_contract)) as PlanReady;
      expect(again.plan.arrival!.station.number, 3);
    });

    test('a chosen origin needs no position', () {
      container.listen(tripPlanProvider(_contract), (_, _) {});
      container.read(_viewProvider.notifier).set([
        station(1, at: east(here, 100), mechanical: 4),
        station(2, at: east(capitole, 50), docks: 6),
      ]);
      final origin = Place(label: 'Départ', position: here, kind: PlaceKind.address);
      planner()
        ..edit(PlannerField.origin)
        ..choose(origin)
        ..choose(_theatre);
      final ready = container.read(tripPlanProvider(_contract)) as PlanReady;
      expect(ready.from, here);
      expect(ready.plan.departure!.station.number, 1);
    });

    test('a refused location is a failure', () async {
      container = testContainer(
        overrides: [
          ...testOverrides(location: FakeLocationSource(refusal: StateError('denied'))),
          geocoderProvider.overrideWithValue(geocoder),
          currentContractProvider.overrideWithValue(_toulouse),
          stationsProvider(_contract).overrideWith((ref) => ref.watch(_viewProvider)),
        ],
      );
      addTearDown(container.dispose);
      container.listen(tripPlanProvider(_contract), (_, _) {});
      container.read(_viewProvider.notifier).set([station(1, mechanical: 3)]);
      container.read(plannerProvider.notifier).choose(_theatre);
      await pumpEventQueue();
      expect(container.read(tripPlanProvider(_contract)), isA<PlanLocationFailed>());
    });

    test('starting the trip records the arrival for the ride screens', () async {
      container = make(fixes: [UserLocation(here, accuracy: 8, at: clock.now())]);
      container.listen(tripPlanProvider(_contract), (_, _) {});
      container.read(_viewProvider.notifier).set([
        station(1, at: east(here, 100), mechanical: 4),
        station(2, at: east(capitole, 50), docks: 6),
      ]);
      container.read(plannerProvider.notifier).choose(_theatre);
      await pumpEventQueue();
      final ready = container.read(tripPlanProvider(_contract)) as PlanReady;
      final started = container.read(plannerProvider.notifier).start(_contract, ready);
      expect(started, isTrue);
      final active = container.read(activePlanControllerProvider)!;
      expect(active.contract, _contract);
      expect(active.arrivalStation, 2);
      expect(active.departureStation, 1);
      expect(active.destination, _theatre.position);
      expect(active.destinationLabel, 'Théâtre du Capitole');
    });
  });

  group('here', () {
    test('named after the nearest station in memory, without the network', () async {
      container = make(fixes: [UserLocation(capitole, accuracy: 8, at: clock.now())]);
      container.listen(hereStationProvider(_contract), (_, _) {});
      container.read(_viewProvider.notifier).set([
        station(1, at: east(capitole, 400)),
        station(2, at: north(capitole, 150), open: false),
      ]);
      await pumpEventQueue();
      expect(container.read(hereStationProvider(_contract)), 'Station 2');
      expect(geocoder.searches, isEmpty);
    });

    test('plain "Ma position" beyond about 500 m or without a position', () async {
      container.listen(hereStationProvider(_contract), (_, _) {});
      container.read(_viewProvider.notifier).set([station(1, at: capitole)]);
      await pumpEventQueue();
      expect(container.read(hereStationProvider(_contract)), isNull);

      container = make(fixes: [UserLocation(capitole, accuracy: 8, at: clock.now())]);
      container.listen(hereStationProvider(_contract), (_, _) {});
      container.read(_viewProvider.notifier).set([station(1, at: east(capitole, 700))]);
      await pumpEventQueue();
      expect(container.read(hereStationProvider(_contract)), isNull);
    });
  });
}
