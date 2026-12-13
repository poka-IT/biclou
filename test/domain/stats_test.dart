import 'package:biclou/data/account/models/stats.dart';
import 'package:biclou/data/account/models/trip.dart';
import 'package:biclou/domain/stats.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

StatsSeries _series(StatsType type, StatsPeriod p, num total, Map<String, num> values) =>
    StatsSeries(type: type, rawType: type.api, periodicity: p, total: total, values: values);

void main() {
  group('StatsWindow', () {
    test('a week starts on Monday at local midnight and lasts 7 days', () {
      // Thursday 10 December 2026.
      final w = StatsWindow.at(StatsPeriod.week, DateTime(2026, 12, 10, 15, 30));
      expect(w.start, DateTime(2026, 12, 7));
      expect(w.end, DateTime(2026, 12, 14));
      expect(w.buckets, StatsPeriod.week.buckets);
    });

    test('a month has as many buckets as days', () {
      final feb = StatsWindow.at(StatsPeriod.month, DateTime(2026, 2, 14));
      expect(feb.start, DateTime(2026, 2));
      expect(feb.end, DateTime(2026, 3));
      expect(feb.buckets, hasLength(28));
      expect(StatsWindow.at(StatsPeriod.month, DateTime(2024, 2, 1)).buckets, hasLength(29));
      expect(StatsWindow.at(StatsPeriod.month, DateTime(2026, 12, 31)).buckets.last, '31');
    });

    test('a year runs January to December', () {
      final y = StatsWindow.at(StatsPeriod.year, DateTime(2026, 7, 4));
      expect(y.start, DateTime(2026));
      expect(y.end, DateTime(2027));
      expect(y.buckets.first, 'JANUARY');
    });

    test('shifts back and forth by whole periods', () {
      final w = StatsWindow.at(StatsPeriod.month, DateTime(2026, 1, 20));
      expect(w.shift(-1).start, DateTime(2025, 12));
      expect(w.shift(1).start, DateTime(2026, 2));
      final week = StatsWindow.at(StatsPeriod.week, DateTime(2026, 3, 30));
      expect(week.shift(1).start, DateTime(2026, 4, 6));
      expect(StatsWindow.at(StatsPeriod.year, DateTime(2026)).shift(-2).start, DateTime(2024));
    });

    test('the next window exists only once it has started', () {
      final now = DateTime(2026, 12, 10);
      expect(StatsWindow.at(StatsPeriod.month, now).hasNext(now), isFalse);
      expect(StatsWindow.at(StatsPeriod.month, DateTime(2026, 11, 3)).hasNext(now), isTrue);
    });

    test('contains its start, not its end', () {
      final w = StatsWindow.at(StatsPeriod.week, DateTime(2026, 12, 10));
      expect(w.contains(DateTime(2026, 12, 7)), isTrue);
      expect(w.contains(DateTime(2026, 12, 14)), isFalse);
    });
  });

  group('summarizeStats', () {
    final year = StatsWindow.at(StatsPeriod.year, DateTime(2026, 6));

    test('totals, split by bike type, average and cumulated time, points', () {
      final s = summarizeStats([
        _series(StatsType.tripsCounts, StatsPeriod.year, 16, {'MARCH': 1, 'DECEMBER': 5}),
        _series(StatsType.tripsCountsMechanical, StatsPeriod.year, 9, {'MARCH': 1}),
        _series(StatsType.tripsCountsElectric, StatsPeriod.year, 7, {'DECEMBER': 5}),
        _series(StatsType.tripsDurations, StatsPeriod.year, 109, {'MARCH': 6}),
        _series(StatsType.tripsRewards, StatsPeriod.year, 50, {}),
      ], year);
      expect(s.trips, 16);
      expect(s.mechanical, 9);
      expect(s.electric, 7);
      expect(s.minutes, 109);
      expect(s.averageMinutes, 7); // 109 / 16 = 6.8
      expect(s.points, 50);
      expect(s.bars, hasLength(12));
      expect(s.bars[2].mechanical, 1);
      expect(s.bars[11].electric, 5);
      expect(s.bars[11].total, 5);
      expect(s.bars[0].total, 0);
      expect(s.maxBar, 5);
    });

    test('without a total series, the trips are the sum of both types', () {
      final s = summarizeStats([
        _series(StatsType.tripsCountsMechanical, StatsPeriod.year, 2, {'MAY': 2}),
        _series(StatsType.tripsCountsElectric, StatsPeriod.year, 1, {'MAY': 1}),
      ], year);
      expect(s.trips, 3);
      expect(s.bars[4].total, 3);
    });

    test('missing series stay unknown, never zero', () {
      final s = summarizeStats([
        _series(StatsType.tripsCounts, StatsPeriod.year, 4, {'MAY': 4}),
      ], year);
      expect(s.trips, 4);
      expect(s.mechanical, isNull);
      expect(s.electric, isNull);
      expect(s.minutes, isNull);
      expect(s.averageMinutes, isNull);
      expect(s.points, isNull);
      expect(s.bars[4].total, 4);
    });

    test('no trip (the API answered 404, read as an empty list)', () {
      final s = summarizeStats(const [], year);
      expect(s.trips, 0);
      expect(s.isEmpty, isTrue);
      expect(s.averageMinutes, isNull);
      expect(s.maxBar, 0);
    });

    test('a month window gives one bar per day of that month', () {
      final nov = StatsWindow.at(StatsPeriod.month, DateTime(2026, 11, 2));
      final s = summarizeStats([
        _series(StatsType.tripsCounts, StatsPeriod.month, 2, {'30': 2, '31': 9}),
      ], nov);
      expect(s.bars, hasLength(30));
      expect(s.bars.last.total, 2);
    });
  });

  group('straightLineDistance', () {
    final week = StatsWindow.at(StatsPeriod.week, DateTime(2026, 12, 10));
    final positions = {
      1: const LatLng(43.6, 1.44),
      2: const LatLng(43.61, 1.44),
      3: const LatLng(43.6, 1.45),
    };
    LatLng? at(int n) => positions[n];

    Trip trip(String id, DateTime start, int? from, int? to) =>
        Trip(id: id, startedAt: start, startStation: from, endStation: to);

    test('adds the station-to-station distance of the trips of the window', () {
      final d = straightLineDistance(
        [
          trip('a', DateTime(2026, 12, 8, 9), 1, 2),
          trip('b', DateTime(2026, 12, 9, 9), 2, 1),
          // Outside the window.
          trip('c', DateTime(2026, 12, 1, 9), 1, 2),
        ],
        week,
        at,
      );
      expect(d.counted, 2);
      expect(d.considered, 2);
      expect(d.metres, closeTo(2 * 1112, 5));
    });

    test('a trip without both stations, or with an unknown station, is not counted', () {
      final d = straightLineDistance(
        [
          trip('a', DateTime(2026, 12, 8, 9), 1, 3),
          trip('stripped', DateTime(2026, 12, 8, 10), null, null),
          trip('unknown', DateTime(2026, 12, 8, 11), 1, 99),
        ],
        week,
        at,
      );
      expect(d.considered, 3);
      expect(d.counted, 1);
    });

    test('a round trip to the same station counts zero metres but is counted', () {
      final d = straightLineDistance([trip('a', DateTime(2026, 12, 8, 9), 1, 1)], week, at);
      expect(d.counted, 1);
      expect(d.metres, 0);
    });
  });
}
