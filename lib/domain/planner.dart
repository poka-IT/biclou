import 'package:collection/collection.dart';
import 'package:latlong2/latlong.dart';

import '../core/geo.dart';
import '../data/stations/station.dart';

/// The bike the user wants.
enum BikeChoice {
  any,
  electric,
  mechanical;

  int countAt(Station s) => switch (this) {
    BikeChoice.any => s.bikes,
    BikeChoice.electric => s.electrical,
    BikeChoice.mechanical => s.mechanical,
  };
}

/// Bikes one account may take together: the official app announces up to
/// 5 (App Store description, docs/api.md §6.7), and tickets are bought 5 at
/// most at a time (CGAU 5.1).
const maxRiders = 5;

final class PlanOptions {
  const PlanOptions({
    this.bike = BikeChoice.any,
    this.riders = 1,
    this.margin = 3,
    this.candidates = 5,
  });

  final BikeChoice bike;

  /// Bikes taken together (the user and their friends): a station must
  /// have this many bikes at the start, this many docks at the end.
  final int riders;

  /// For one rider, below this many bikes (or docks) a station is tight:
  /// the last bike may be broken, the last dock taken while the user
  /// rides. Each extra rider needs one more.
  final int margin;

  /// Stations considered at each end.
  final int candidates;

  /// Fewer than this many bikes or docks leaves no spare for the group.
  int get comfortable => riders + margin - 1;
}

/// One end of a trip: a station and the walk between it and the user's
/// point.
final class PlanStop {
  const PlanStop(
    this.station, {
    required this.metres,
    required this.available,
    required this.tight,
  });

  final Station station;

  /// Straight-line distance to the user's point.
  final double metres;

  /// Bikes of the chosen kind (start) or docks (end).
  final int available;
  final bool tight;

  Duration get walk => walkingTime(metres);
}

enum PlanProblem {
  /// No station can release a bike of the chosen kind near the start.
  noBikes,

  /// No station can take a bike near the destination.
  noDocks,
}

final class TripPlan {
  const TripPlan({
    required this.departure,
    required this.arrival,
    required this.otherDepartures,
    required this.otherArrivals,
    required this.walkOnly,
    this.problem,
  });

  final PlanStop? departure;
  final PlanStop? arrival;
  final List<PlanStop> otherDepartures;
  final List<PlanStop> otherArrivals;

  /// Walking straight from the start to the destination.
  final Duration walkOnly;
  final PlanProblem? problem;

  Duration? get ride {
    final d = departure;
    final a = arrival;
    if (d == null || a == null) return null;
    return cyclingTime(metresBetween(d.station.position, a.station.position));
  }

  /// Door to door: walks, ride, and the time spent taking and docking the
  /// bike ([bikeHandling]).
  Duration? get total => totalWith();

  /// [total] with the street times of the legs known so far; a leg not
  /// routed yet keeps its straight-line estimate.
  Duration? totalWith({Duration? walkTo, Duration? ride, Duration? walkFrom}) {
    final d = departure;
    final a = arrival;
    final r = ride ?? this.ride;
    if (d == null || a == null || r == null) return null;
    return (walkTo ?? d.walk) + bikeHandling + r + (walkFrom ?? a.walk);
  }

  /// No bike trip, or walking is at least as fast.
  bool get walkIsBetter {
    final t = total;
    return t == null || walkOnly <= t;
  }
}

/// Unlocking (app, swipe, pulling the bike out) plus docking. An estimate;
/// it makes very short trips come out faster on foot, as they are.
const bikeHandling = Duration(seconds: 90);

/// The station of [s] as one end of a plan for [options].
PlanStop planStop(Station s, LatLng point, int available, PlanOptions options) => PlanStop(
  s,
  metres: metresBetween(point, s.position),
  available: available,
  tight: available < options.comfortable,
);

/// Plans a trip from [from] to [to]: the nearest station with a bike for
/// each rider near the start, and the nearest with a dock for each near
/// the destination, plus two alternatives per end, nearest first. A tight
/// station is flagged, never skipped: the user chooses.
TripPlan planTrip({
  required Iterable<Station> stations,
  required LatLng from,
  required LatLng to,
  PlanOptions options = const PlanOptions(),
}) {
  final riders = options.riders < 1 ? 1 : options.riders;
  final starts = [
    for (final s in stations)
      if (s.canRent && options.bike.countAt(s) >= riders)
        planStop(s, from, options.bike.countAt(s), options),
  ].sortedBy<num>((p) => p.metres).take(options.candidates).toList();
  final ends = [
    for (final s in stations)
      if (s.canReturn && s.stands >= riders) planStop(s, to, s.stands, options),
  ].sortedBy<num>((p) => p.metres).take(options.candidates).toList();

  final departure = starts.firstOrNull;
  final arrival =
      ends.firstWhereOrNull((a) => a.station.number != departure?.station.number) ??
      ends.firstOrNull;

  return TripPlan(
    departure: departure,
    arrival: arrival,
    otherDepartures: starts.where((s) => s != departure).take(2).toList(),
    otherArrivals: ends.where((s) => s != arrival).take(2).toList(),
    walkOnly: walkingTime(metresBetween(from, to)),
    problem: starts.isEmpty ? PlanProblem.noBikes : (ends.isEmpty ? PlanProblem.noDocks : null),
  );
}

enum ArrivalStatus {
  ok,

  /// Docks remain, fewer than the margin.
  tight,

  /// No dock left.
  full,

  /// The station cannot take bikes (closed, maintenance, gone).
  closed,
}

final class ArrivalCheck {
  const ArrivalCheck(this.status, {this.alternative});
  final ArrivalStatus status;

  /// The nearest other station with docks, when the planned one is at risk.
  final PlanStop? alternative;
}

/// Re-checks the planned [arrival] station against fresh [stations] while
/// the user rides, and proposes the nearest other station with docks when it
/// is at risk. A group of [riders] needs a dock each: fewer than that is
/// full for the group.
ArrivalCheck checkArrival({
  required int arrival,
  required Iterable<Station> stations,
  required LatLng destination,
  int margin = 3,
  int riders = 1,
}) {
  final options = PlanOptions(margin: margin, riders: riders);
  final planned = stations.firstWhereOrNull((s) => s.number == arrival);
  final status = switch (planned) {
    null => ArrivalStatus.closed,
    Station(canReturn: false) => ArrivalStatus.closed,
    Station(:final stands) when stands < riders => ArrivalStatus.full,
    Station(:final stands) when stands < options.comfortable => ArrivalStatus.tight,
    _ => ArrivalStatus.ok,
  };
  if (status == ArrivalStatus.ok) return const ArrivalCheck(ArrivalStatus.ok);
  final alternative = stations
      .where((s) => s.number != arrival && s.canReturn && s.stands >= riders)
      .map(
        (s) => PlanStop(
          s,
          metres: metresBetween(destination, s.position),
          available: s.stands,
          tight: s.stands < options.comfortable,
        ),
      )
      .sortedBy<num>((p) => p.metres)
      .firstOrNull;
  return ArrivalCheck(status, alternative: alternative);
}
