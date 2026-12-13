/// The statistics screen's rules: the period shown, the totals of
/// `GET /accounts/{id}/stats` (docs/api.md §5.7, §7.4) and the one figure
/// the API does not give, a straight-line distance.
library;

import 'package:latlong2/latlong.dart';

import '../core/geo.dart';
import '../data/account/models/stats.dart';
import '../data/account/models/trip.dart';

/// One week (Monday to Sunday), month or year, in local time. [end] is
/// excluded. The API receives both bounds in UTC (`AccountApi.stats`).
final class StatsWindow {
  const StatsWindow._(this.period, this.start, this.end);

  /// The window of [period] that contains [t].
  factory StatsWindow.at(StatsPeriod period, DateTime t) {
    final local = t.isUtc ? t.toLocal() : t;
    final start = switch (period) {
      StatsPeriod.week => DateTime(
        local.year,
        local.month,
        local.day - (local.weekday - DateTime.monday),
      ),
      StatsPeriod.month => DateTime(local.year, local.month),
      StatsPeriod.year || StatsPeriod.unknown => DateTime(local.year),
    };
    return StatsWindow._(period, start, _advance(period, start, 1));
  }

  final StatsPeriod period;
  final DateTime start;
  final DateTime end;

  // Calendar arithmetic on the fields, not on durations: a week across a
  // daylight-saving change is 167 or 169 hours long.
  static DateTime _advance(StatsPeriod p, DateTime start, int n) => switch (p) {
    StatsPeriod.week => DateTime(start.year, start.month, start.day + 7 * n),
    StatsPeriod.month => DateTime(start.year, start.month + n),
    StatsPeriod.year || StatsPeriod.unknown => DateTime(start.year + n),
  };

  /// The window [n] periods later (earlier when negative).
  StatsWindow shift(int n) {
    final s = _advance(period, start, n);
    return StatsWindow._(period, s, _advance(period, s, 1));
  }

  /// Whether the following window has begun at [now].
  bool hasNext(DateTime now) => !end.isAfter(now);

  bool contains(DateTime t) {
    final local = t.isUtc ? t.toLocal() : t;
    return !local.isBefore(start) && local.isBefore(end);
  }

  /// Bucket keys of the answer, in calendar order: weekdays, the days of
  /// this month, or months.
  List<String> get buckets => switch (period) {
    StatsPeriod.month => [
      for (var d = 1; d <= DateTime(start.year, start.month + 1, 0).day; d++) '$d',
    ],
    _ => period.buckets,
  };

  @override
  bool operator ==(Object other) =>
      other is StatsWindow && other.period == period && other.start == start;

  @override
  int get hashCode => Object.hash(period, start);
}

/// One bar of the chart.
final class StatsBar {
  const StatsBar(this.key, {this.mechanical = 0, this.electric = 0, this.total = 0});

  /// Bucket key (`MONDAY`, `12`, `MARCH`).
  final String key;
  final num mechanical;
  final num electric;

  /// The `TRIPS_COUNTS` value, else mechanical plus electric.
  final num total;
}

/// What the screen shows for a window. A null figure means the API did not
/// send its series; it is hidden, never shown as zero.
final class StatsSummary {
  const StatsSummary({
    required this.trips,
    required this.bars,
    this.mechanical,
    this.electric,
    this.minutes,
    this.points,
  });

  final num trips;
  final num? mechanical;
  final num? electric;

  /// `TRIPS_DURATIONS` total, minutes.
  final num? minutes;

  /// `TRIPS_REWARDS` total, loyalty points.
  final num? points;
  final List<StatsBar> bars;

  bool get isEmpty => trips == 0;

  /// Minutes per trip, rounded; null without durations or trips.
  int? get averageMinutes => minutes == null || trips == 0 ? null : (minutes! / trips).round();

  num get maxBar => bars.fold<num>(0, (m, b) => b.total > m ? b.total : m);
}

StatsSummary summarizeStats(List<StatsSeries> series, StatsWindow window) {
  StatsSeries? of(StatsType t) {
    for (final s in series) {
      if (s.type == t) return s;
    }
    return null;
  }

  final counts = of(StatsType.tripsCounts);
  final meca = of(StatsType.tripsCountsMechanical);
  final elec = of(StatsType.tripsCountsElectric);
  final bars = [
    for (final k in window.buckets)
      StatsBar(
        k,
        mechanical: meca?.values[k] ?? 0,
        electric: elec?.values[k] ?? 0,
        total: counts?.values[k] ?? (meca?.values[k] ?? 0) + (elec?.values[k] ?? 0),
      ),
  ];
  final trips =
      counts?.total ?? (meca == null && elec == null ? 0 : (meca?.total ?? 0) + (elec?.total ?? 0));
  return StatsSummary(
    trips: trips,
    mechanical: meca?.total,
    electric: elec?.total,
    minutes: of(StatsType.tripsDurations)?.total,
    points: of(StatsType.tripsRewards)?.total,
    bars: bars,
  );
}

/// The station-to-station distance of trips, as the crow flies. The API
/// gives no distance (docs/api.md §7.4 lists every stats type); this one
/// is a lower bound computed from the station positions, and the screen
/// says so with [counted] out of [considered].
final class StraightLine {
  const StraightLine({required this.metres, required this.counted, required this.considered});

  final double metres;

  /// Trips whose two stations are known.
  final int counted;

  /// Trips of the window in the local history.
  final int considered;
}

/// Sums the distance between start and end stations of the [trips] that
/// started in [window]. [position] gives a station's position, or null.
StraightLine straightLineDistance(
  Iterable<Trip> trips,
  StatsWindow window,
  LatLng? Function(int station) position,
) {
  var metres = 0.0;
  var counted = 0;
  var considered = 0;
  for (final t in trips) {
    final when = t.startedAt ?? t.endedAt;
    if (when == null || !window.contains(when)) continue;
    considered++;
    final from = t.startStation == null ? null : position(t.startStation!);
    final to = t.endStation == null ? null : position(t.endStation!);
    if (from == null || to == null) continue;
    counted++;
    if (t.startStation != t.endStation) metres += metresBetween(from, to);
  }
  return StraightLine(metres: metres, counted: counted, considered: considered);
}
