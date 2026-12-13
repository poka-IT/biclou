/// Aggregated trip statistics, `GET /accounts/{id}/stats` (docs/api.md §5.7).
library;

import '../../../core/json.dart';
import 'common.dart';

/// `period` of a stats query, which also names the buckets of the answer:
/// `MONDAY`...`SUNDAY` for a week, `"1"`...`"31"` for a month,
/// `JANUARY`...`DECEMBER` for a year.
enum StatsPeriod {
  week('WEEK'),
  month('MONTH'),
  year('YEAR'),
  unknown('');

  const StatsPeriod(this.api);

  final String api;

  static StatsPeriod fromApi(String? v) =>
      values.firstWhere((e) => e.api == v, orElse: () => unknown);

  /// Bucket keys in calendar order.
  List<String> get buckets => switch (this) {
    week => const ['MONDAY', 'TUESDAY', 'WEDNESDAY', 'THURSDAY', 'FRIDAY', 'SATURDAY', 'SUNDAY'],
    month => [for (var d = 1; d <= 31; d++) '$d'],
    year => const [
      'JANUARY',
      'FEBRUARY',
      'MARCH',
      'APRIL',
      'MAY',
      'JUNE',
      'JULY',
      'AUGUST',
      'SEPTEMBER',
      'OCTOBER',
      'NOVEMBER',
      'DECEMBER',
    ],
    unknown => const [],
  };
}

/// `statsType`, repeatable in the query (DC §5.6; docs/api.md §5.7, §7.4).
enum StatsType {
  tripsCounts('TRIPS_COUNTS'),
  tripsCountsMechanical('TRIPS_COUNTS_MECA'),
  tripsCountsElectric('TRIPS_COUNTS_ELEC'),

  /// Minutes.
  tripsDurations('TRIPS_DURATIONS'),
  tripsRewards('TRIPS_REWARDS'),
  unknown('');

  const StatsType(this.api);

  final String api;

  static StatsType fromApi(String? v) =>
      values.firstWhere((e) => e.api == v, orElse: () => unknown);
}

/// One series of the answer:
/// `{ statsType, periodTotal, periodicity, values: { MONDAY: 0, ... } }`.
final class StatsSeries {
  const StatsSeries({
    required this.type,
    required this.rawType,
    this.periodicity = StatsPeriod.unknown,
    this.total = 0,
    this.values = const {},
  });

  factory StatsSeries.fromJson(Json json) {
    final raw = json.requiredStr('statsType');
    final values = <String, num>{};
    final map = json.obj('values');
    if (map != null) {
      for (final e in map.entries) {
        final v = asDouble(e.value);
        if (v != null) values[e.key] = v == v.roundToDouble() ? v.toInt() : v;
      }
    }
    return StatsSeries(
      type: StatsType.fromApi(raw),
      rawType: raw,
      periodicity: StatsPeriod.fromApi(json.str('periodicity')),
      total: json.number('periodTotal') ?? 0,
      values: values,
    );
  }

  final StatsType type;
  final String rawType;
  final StatsPeriod periodicity;

  /// `periodTotal`: trips, minutes or points over the whole period.
  final num total;

  /// Bucket name to value, as sent.
  final Map<String, num> values;

  /// Values in calendar order, 0 for a missing bucket. Buckets this client
  /// does not know are appended in the order sent.
  List<MapEntry<String, num>> get ordered {
    final known = periodicity.buckets;
    return [
      for (final k in known) MapEntry(k, values[k] ?? 0),
      for (final e in values.entries)
        if (!known.contains(e.key)) e,
    ];
  }
}
