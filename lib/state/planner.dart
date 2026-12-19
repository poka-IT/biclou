import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' show ProviderListenableSelect;
import 'package:latlong2/latlong.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../core/error/failure.dart';
import '../core/geo.dart';
import '../core/log/log.dart';
import '../core/log/redact.dart';
import '../core/pref_keys.dart';
import '../data/geo/place.dart';
import '../data/stations/station.dart';
import '../domain/plan_choice.dart';
import '../domain/plan_places.dart';
import '../domain/planner.dart';
import '../domain/recent_places.dart';
import '../domain/station_search.dart';
import 'account_bookmarks.dart';
import 'city.dart';
import 'environment.dart';
import 'location.dart';
import 'plan.dart';
import 'services.dart';
import 'stations.dart';

part 'planner.g.dart';

// State of the trip planner ("Où allez-vous ?", "Trajet conseillé"). The
// rules are pure functions of lib/domain (station search, recents, plan
// choice); the geocoder is lib/data/geo. Nothing here is kept alive: the
// planner starts afresh each time it is opened.

/// Pause in the typing before the geocoder is asked.
const searchDebounce = Duration(milliseconds: 250);

/// Shorter texts match stations only: Photon answers noise below this.
const minPlaceQuery = 3;

/// About 100 m: the user's position as the planner watches it, so that a
/// small drift of the fix rebuilds nothing. Used on the phone only.
LatLng _fine(LatLng p) => LatLng(roundCoord(p.latitude), roundCoord(p.longitude));

/// The user's position at about 100 m, null while unknown.
LatLng? _here(Ref ref) => ref.watch(
  userLocationProvider.select((l) => l.value == null ? null : _fine(l.value!.position)),
);

/// Recent destinations, most recent first, saved in the preferences.
@riverpod
class RecentPlaces extends _$RecentPlaces {
  @override
  List<Place> build() =>
      decodeRecentPlaces(ref.watch(preferencesProvider).getString(PrefKeys.recentPlaces));

  Future<void> remember(Place place) => _save(rememberPlace(state, place));

  Future<void> forget(Place place) => _save([
    for (final p in state)
      if (!p.sameAs(place)) p,
  ]);

  Future<void> _save(List<Place> places) async {
    state = places;
    await ref
        .read(preferencesProvider)
        .setString(PrefKeys.recentPlaces, encodeRecentPlaces(places));
  }
}

/// Which end of the trip the search fills.
enum PlannerField { origin, destination }

/// What the user typed and chose.
final class PlannerState {
  const PlannerState({
    this.query = '',
    this.editing = PlannerField.destination,
    this.origin,
    this.destination,
    this.bike = BikeChoice.any,
    this.riders = 1,
    this.departurePick,
    this.arrivalPick,
  });

  final String query;
  final PlannerField editing;

  /// Null: the user's position.
  final Place? origin;
  final Place? destination;
  final BikeChoice bike;

  /// Bikes for the trip: the user and the friends riding along.
  final int riders;

  /// Stations the user picked among the alternatives (numbers).
  final int? departurePick;
  final int? arrivalPick;

  PlannerState copyWith({
    String? query,
    PlannerField? editing,
    Place? Function()? origin,
    Place? Function()? destination,
    BikeChoice? bike,
    int? riders,
    int? Function()? departurePick,
    int? Function()? arrivalPick,
  }) => PlannerState(
    query: query ?? this.query,
    editing: editing ?? this.editing,
    origin: origin == null ? this.origin : origin(),
    destination: destination == null ? this.destination : destination(),
    bike: bike ?? this.bike,
    riders: riders ?? this.riders,
    departurePick: departurePick == null ? this.departurePick : departurePick(),
    arrivalPick: arrivalPick == null ? this.arrivalPick : arrivalPick(),
  );
}

@riverpod
class Planner extends _$Planner {
  @override
  PlannerState build() => const PlannerState();

  void setQuery(String query) => state = state.copyWith(query: query);

  /// Starts editing [field]: the search now fills it.
  void edit(PlannerField field) => state = state.copyWith(editing: field, query: '');

  /// Sets the field being edited to [place]. A destination is remembered
  /// among the recents; after an origin, the destination is edited next.
  void choose(Place place) {
    if (state.editing == PlannerField.origin) {
      state = state.copyWith(
        origin: () => place,
        editing: PlannerField.destination,
        query: '',
        departurePick: () => null,
      );
      log.i('plan', 'origin chosen', {'kind': place.kind.name});
      return;
    }
    state = state.copyWith(
      destination: () => place,
      query: '',
      departurePick: () => null,
      arrivalPick: () => null,
    );
    log.i('plan', 'destination chosen', {'kind': place.kind.name});
    ref.read(recentPlacesProvider.notifier).remember(place).ignore();
  }

  /// Sets [point], pressed on the map and provisionally named, as the
  /// destination, leaving from the user's position. The geocoder then names
  /// it after what is there ([namePoint]), unless another destination was
  /// chosen meanwhile. Not remembered among the recents yet: a long press is
  /// quick to make by mistake or to try a few points; [start] remembers the
  /// point a trip goes to.
  void choosePoint(Place point) {
    state = state.copyWith(
      origin: () => null,
      destination: () => point,
      editing: PlannerField.destination,
      query: '',
      departurePick: () => null,
      arrivalPick: () => null,
    );
    log.i('plan', 'point pressed on the map');
    unawaited(_name(point));
  }

  Future<void> _name(Place point) async {
    final List<Place> found;
    try {
      found = await ref.read(geocoderProvider).reverse(point.position);
    } on AppFailure {
      // Logged by the geocoder; the provisional name stays.
      return;
    }
    if (!ref.mounted || !identical(state.destination, point)) return;
    final named = namePoint(point, found);
    log.i('plan', 'point named', {'named': named != null});
    if (named != null) state = state.copyWith(destination: () => named);
  }

  /// Leave from the user's position again.
  void useMyPosition() => state = state.copyWith(
    origin: () => null,
    editing: PlannerField.destination,
    query: '',
    departurePick: () => null,
  );

  void clearDestination() => state = state.copyWith(
    destination: () => null,
    editing: PlannerField.destination,
    query: '',
    arrivalPick: () => null,
  );

  /// Exchanges origin and destination, when both are places.
  void swap() {
    final o = state.origin;
    final d = state.destination;
    if (o == null || d == null) return;
    state = state.copyWith(
      origin: () => d,
      destination: () => o,
      departurePick: () => null,
      arrivalPick: () => null,
    );
  }

  void setBike(BikeChoice bike) => state = state.copyWith(bike: bike, departurePick: () => null);

  /// Bikes for the group, from 1 to [maxRiders]. A picked station that
  /// cannot serve the group is dropped by the plan itself.
  void setRiders(int riders) => state = state.copyWith(riders: riders.clamp(1, maxRiders));

  void pickDeparture(int station) => state = state.copyWith(departurePick: () => station);

  void pickArrival(int station) => state = state.copyWith(arrivalPick: () => station);

  /// Hands the planned trip to the ride screens ([ActivePlanController]).
  /// False when the plan has no station at one end.
  bool start(String contract, PlanReady ready) {
    final departure = ready.plan.departure;
    final arrival = ready.plan.arrival;
    if (departure == null || arrival == null) return false;
    ref
        .read(activePlanControllerProvider.notifier)
        .start(
          ActivePlan(
            contract: contract,
            destination: ready.to,
            destinationLabel: ready.destination.label,
            arrivalStation: arrival.station.number,
            departureStation: departure.station.number,
            riders: state.riders,
          ),
        );
    log.i('plan', 'trip started', {
      'departure': departure.station.number,
      'arrival': arrival.station.number,
      'bike': state.bike.name,
      'metres': metresBetween(ready.from, ready.to).round(),
      'picked': state.departurePick != null || state.arrivalPick != null,
    });
    // A point pressed on the map joins the recents once a trip goes there.
    if (ready.destination.kind == PlaceKind.point) {
      ref.read(recentPlacesProvider.notifier).remember(ready.destination).ignore();
    }
    return true;
  }
}

/// Bookmarked stations of the signed-in account that exist in [contract],
/// in bookmark order. Empty while signed out or while the profile loads.
@riverpod
List<Station> favoriteStationsForPlan(Ref ref, String contract) {
  final bookmarks = ref.watch(stationBookmarksProvider.select((b) => b.value));
  if (bookmarks == null || bookmarks.isEmpty) return const [];
  final stations = ref.watch(stationsProvider(contract).select((v) => v.stations));
  return favoriteStations(stations, bookmarks);
}

/// Stations of [contract] whose name matches the query: local, immediate.
@riverpod
List<Station> stationMatches(Ref ref, String contract) {
  final query = ref.watch(plannerProvider.select((s) => s.query));
  final stations = ref.watch(stationsProvider(contract).select((v) => v.stations));
  return searchStations(stations, query, near: _here(ref));
}

/// Addresses and places matching the query, from the geocoder, once the
/// typing pauses for [searchDebounce]. A newer query cancels the request
/// in flight; the previous results stay visible meanwhile.
///
/// The geocoder gets the text and the city's public centre, never the
/// user's position: [placeMatches] orders the answer on the phone.
@riverpod
Future<List<Place>> placeResults(Ref ref, String contract) async {
  final query = ref.watch(plannerProvider.select((s) => s.query.trim()));
  final centre = ref.watch(currentContractProvider.select((c) => c?.center));
  final geocoder = ref.watch(geocoderProvider);
  if (query.length < minPlaceQuery || centre == null) return const [];
  await Future<void>.delayed(searchDebounce);
  if (!ref.mounted) throw AppFailure(FailureKind.cancelled, operation: 'geocode');
  final cancel = CancelToken();
  ref.onDispose(cancel.cancel);
  return geocoder.search(query, centre: centre, cancel: cancel);
}

/// [placeResults] nearest first from the user, when the position is known.
/// A move of the user reorders the list without asking the geocoder again.
@riverpod
AsyncValue<List<Place>> placeMatches(Ref ref, String contract) =>
    ref.watch(placeResultsProvider(contract)).whenData((p) => nearestFirst(p, _here(ref)));

/// Name of the station nearest to the user within about 500 m, to label
/// "Ma position · près de …"; null without a position or a station close
/// enough. From the stations in memory, without any network.
@riverpod
String? hereStation(Ref ref, String contract) {
  final here = _here(ref);
  if (here == null) return null;
  final stations = ref.watch(stationsProvider(contract).select((v) => v.stations));
  return stationNear(stations, here);
}

/// Where the planner stands.
sealed class PlanStatus {
  const PlanStatus();
}

/// No destination chosen yet.
final class PlanNeedsDestination extends PlanStatus {
  const PlanNeedsDestination();
}

/// Leaving from the user's position, which is not known yet.
final class PlanLocating extends PlanStatus {
  const PlanLocating();
}

/// Leaving from the user's position, which cannot be read.
final class PlanLocationFailed extends PlanStatus {
  const PlanLocationFailed(this.failure);
  final AppFailure failure;
}

/// No station data yet.
final class PlanLoadingStations extends PlanStatus {
  const PlanLoadingStations();
}

/// No station data, and the sources failed.
final class PlanStationsFailed extends PlanStatus {
  const PlanStationsFailed(this.failure);
  final AppFailure failure;
}

final class PlanReady extends PlanStatus {
  const PlanReady({
    required this.plan,
    required this.from,
    required this.to,
    required this.destination,
    required this.origin,
    required this.dataAt,
  });

  final TripPlan plan;
  final LatLng from;
  final LatLng to;
  final Place destination;

  /// Null: leaving from the user's position.
  final Place? origin;

  bool get fromHere => origin == null;

  /// Age reference of the counts the plan rests on.
  final DateTime? dataAt;
}

/// The advised trip, computed by [planWithChoice] from the live stations
/// and the user's position: recomputed when either changes.
@riverpod
PlanStatus tripPlan(Ref ref, String contract) {
  // Everything but the text being typed.
  final s = ref.watch(
    plannerProvider.select(
      (s) => (
        origin: s.origin,
        destination: s.destination,
        bike: s.bike,
        riders: s.riders,
        departurePick: s.departurePick,
        arrivalPick: s.arrivalPick,
      ),
    ),
  );
  final destination = s.destination;
  if (destination == null) return const PlanNeedsDestination();
  LatLng? from = s.origin?.position;
  if (from == null) {
    final location = ref.watch(userLocationProvider);
    from = location.value?.position;
    if (from == null) {
      return location.hasError
          ? PlanLocationFailed(AppFailure.from(location.error!))
          : const PlanLocating();
    }
  }
  final view = ref.watch(stationsProvider(contract));
  if (view.isEmpty) {
    return view.error != null ? PlanStationsFailed(view.error!) : const PlanLoadingStations();
  }
  return PlanReady(
    plan: planWithChoice(
      stations: view.stations,
      from: from,
      to: destination.position,
      options: PlanOptions(bike: s.bike, riders: s.riders),
      departure: s.departurePick,
      arrival: s.arrivalPick,
    ),
    from: from,
    to: destination.position,
    destination: destination,
    origin: s.origin,
    dataAt: view.dataAt,
  );
}
