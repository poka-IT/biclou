import 'package:collection/collection.dart';
import 'package:latlong2/latlong.dart';

import '../data/stations/station.dart';
import 'planner.dart';

/// [planTrip], then the stations the user picked among the alternatives:
/// [departure] and [arrival] are station numbers. A pick that no longer
/// serves (no bike of the chosen kind, no dock, closed) is ignored, so a
/// refresh of the counts never keeps the user on an empty station. The
/// stop replaced by a pick becomes the first alternative. Departure and
/// arrival are never the same station.
TripPlan planWithChoice({
  required Iterable<Station> stations,
  required LatLng from,
  required LatLng to,
  PlanOptions options = const PlanOptions(),
  int? departure,
  int? arrival,
}) {
  final plan = planTrip(stations: stations, from: from, to: to, options: options);
  final riders = options.riders < 1 ? 1 : options.riders;

  PlanStop? pickedDeparture;
  if (departure != null) {
    final s = stations.firstWhereOrNull((s) => s.number == departure);
    if (s != null && s.canRent && options.bike.countAt(s) >= riders) {
      pickedDeparture = planStop(s, from, options.bike.countAt(s), options);
    }
  }
  final dep = pickedDeparture ?? plan.departure;

  PlanStop? pickedArrival;
  if (arrival != null && arrival != dep?.station.number) {
    final s = stations.firstWhereOrNull((s) => s.number == arrival);
    if (s != null && s.canReturn && s.stands >= riders) {
      pickedArrival = planStop(s, to, s.stands, options);
    }
  }
  var arr = pickedArrival ?? plan.arrival;
  final arrivalPool = [?plan.arrival, ...plan.otherArrivals];
  if (arr != null && arr.station.number == dep?.station.number) {
    arr = arrivalPool.firstWhereOrNull((a) => a.station.number != dep?.station.number);
  }

  List<PlanStop> others(List<PlanStop> pool, PlanStop? chosen, PlanStop? opposite) {
    final seen = <int>{?chosen?.station.number, ?opposite?.station.number};
    return [
      for (final s in pool)
        if (seen.add(s.station.number)) s,
    ].take(2).toList();
  }

  return TripPlan(
    departure: dep,
    arrival: arr,
    otherDepartures: others([?plan.departure, ...plan.otherDepartures], dep, arr),
    otherArrivals: others(arrivalPool, arr, dep),
    walkOnly: plan.walkOnly,
    problem: plan.problem,
  );
}

/// What the trip screen leads with.
enum PlanAdvice {
  /// Take a bike: [TripPlan.departure] to [TripPlan.arrival].
  bike,

  /// Walking is at least as fast.
  walk,

  /// No station near the start has a bike of the chosen kind.
  noBikes,

  /// No station near the destination has a free dock.
  noDocks,
}

PlanAdvice adviceFor(TripPlan plan) => switch (plan.problem) {
  PlanProblem.noBikes => PlanAdvice.noBikes,
  PlanProblem.noDocks => PlanAdvice.noDocks,
  null => plan.walkIsBetter ? PlanAdvice.walk : PlanAdvice.bike,
};
