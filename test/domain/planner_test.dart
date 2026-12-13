import 'package:biclou/core/geo.dart';
import 'package:biclou/domain/planner.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/builders.dart';

void main() {
  // Origin at the Capitole, destination 3 km east.
  const from = capitole;
  final to = east(capitole, 3000);

  group('planTrip', () {
    test('nearest station with bikes at the start, with docks at the end', () {
      final plan = planTrip(
        stations: [
          station(1, at: east(from, 120), mechanical: 4, docks: 2),
          station(2, at: east(from, 60), docks: 9), // no bike
          station(3, at: east(from, 2950), docks: 0, mechanical: 8), // no dock
          station(4, at: east(from, 2900), docks: 6),
        ],
        from: from,
        to: to,
      );
      expect(plan.departure!.station.number, 1);
      expect(plan.arrival!.station.number, 4);
      expect(plan.problem, isNull);
    });

    test('durations: walk, ride, walk', () {
      final d = station(1, at: east(from, 125), mechanical: 4);
      final a = station(2, at: east(from, 2875), docks: 6);
      final plan = planTrip(stations: [d, a], from: from, to: to);
      expect(plan.departure!.walk, walkingTime(125));
      expect(plan.ride, cyclingTime(2750));
      expect(plan.arrival!.walk, walkingTime(125));
      expect(plan.total, walkingTime(125) + bikeHandling + cyclingTime(2750) + walkingTime(125));
      expect(plan.walkOnly, walkingTime(3000));
      expect(plan.walkIsBetter, isFalse);
    });

    test('street times replace the estimates, leg by leg', () {
      final d = station(1, at: east(from, 125), mechanical: 4);
      final a = station(2, at: east(from, 2875), docks: 6);
      final plan = planTrip(stations: [d, a], from: from, to: to);
      const walkTo = Duration(minutes: 3);
      const ride = Duration(minutes: 11);
      expect(
        plan.totalWith(walkTo: walkTo, ride: ride),
        walkTo + bikeHandling + ride + walkingTime(125),
      );
      expect(plan.totalWith(), plan.total);
      final none = planTrip(stations: [d], from: from, to: to);
      expect(none.totalWith(ride: ride), isNull);
    });

    test('a station that cannot release or take bikes is skipped', () {
      final plan = planTrip(
        stations: [
          station(1, at: east(from, 50), mechanical: 4, connected: false),
          station(2, at: east(from, 70), mechanical: 4, renting: false),
          station(3, at: east(from, 200), mechanical: 4),
          station(4, at: east(from, 2990), docks: 4, returning: false),
          station(5, at: east(from, 2980), docks: 4, connected: false), // docks lock offline
        ],
        from: from,
        to: to,
      );
      expect(plan.departure!.station.number, 3);
      expect(plan.arrival!.station.number, 5);
    });

    test('an electric bike counts only electric bikes', () {
      final plan = planTrip(
        stations: [
          station(1, at: east(from, 50), mechanical: 6),
          station(2, at: east(from, 300), electrical: 2),
          station(3, at: east(from, 2990), docks: 4),
        ],
        from: from,
        to: to,
        options: const PlanOptions(bike: BikeChoice.electric),
      );
      expect(plan.departure!.station.number, 2);
      expect(plan.departure!.available, 2);
    });

    test('the nearest station is preselected at each end, even a tight one', () {
      // The user picks among the alternatives; the planner no longer
      // trades walking for a margin behind their back.
      final plan = planTrip(
        stations: [
          station(1, at: east(from, 100), mechanical: 1),
          station(2, at: east(from, 180), mechanical: 6),
          station(3, at: east(from, 2990), docks: 1),
          station(4, at: east(from, 2920), docks: 8),
        ],
        from: from,
        to: to,
      );
      expect(plan.departure!.station.number, 1);
      expect(plan.departure!.tight, isTrue);
      expect(plan.arrival!.station.number, 3);
      expect(plan.arrival!.tight, isTrue);
      expect(plan.otherDepartures.map((s) => s.station.number), [2]);
      expect(plan.otherArrivals.map((s) => s.station.number), [4]);
    });

    test('a group needs a bike each at the start and a dock each at the end', () {
      final plan = planTrip(
        stations: [
          station(1, at: east(from, 100), mechanical: 1),
          station(2, at: east(from, 180), mechanical: 3),
          station(3, at: east(from, 2990), docks: 2),
          station(4, at: east(from, 2920), docks: 3),
        ],
        from: from,
        to: to,
        options: const PlanOptions(riders: 3),
      );
      expect(plan.departure!.station.number, 2);
      expect(plan.arrival!.station.number, 4);
      expect(plan.otherDepartures, isEmpty);
      expect(plan.otherArrivals, isEmpty);
      // Three bikes out of three: nothing to spare if one is broken.
      expect(plan.departure!.tight, isTrue);
    });

    test('a group finds no station with enough bikes: says so', () {
      final plan = planTrip(
        stations: [
          station(1, at: east(from, 100), mechanical: 1),
          station(3, at: east(from, 2990), docks: 5),
        ],
        from: from,
        to: to,
        options: const PlanOptions(riders: 2),
      );
      expect(plan.problem, PlanProblem.noBikes);
    });

    test('the nearest station is kept when the safe one is far, and flagged', () {
      final plan = planTrip(
        stations: [
          station(1, at: east(from, 100), mechanical: 1),
          station(2, at: north(from, 900), mechanical: 6),
          station(3, at: east(from, 2950), docks: 8),
        ],
        from: from,
        to: to,
      );
      expect(plan.departure!.station.number, 1);
      expect(plan.departure!.tight, isTrue);
      expect(plan.arrival!.tight, isFalse);
    });

    test('never starts and ends at the same station when another exists', () {
      final mid = east(from, 1500);
      final plan = planTrip(
        stations: [
          station(1, at: mid, mechanical: 5, docks: 5),
          station(2, at: east(from, 2900), docks: 5),
          station(3, at: east(from, 100), mechanical: 5),
        ],
        from: from,
        to: to,
      );
      expect(plan.departure!.station.number, isNot(plan.arrival!.station.number));
    });

    test('a short trip is better walked', () {
      final near = east(from, 300);
      final plan = planTrip(
        stations: [
          station(1, at: east(from, 120), mechanical: 4),
          station(2, at: east(from, 200), docks: 4),
        ],
        from: from,
        to: near,
      );
      expect(plan.walkIsBetter, isTrue);
    });

    test('no bike anywhere: says so and still finds where to return', () {
      final plan = planTrip(
        stations: [
          station(1, at: east(from, 100)),
          station(2, at: east(from, 2950), docks: 3),
        ],
        from: from,
        to: to,
      );
      expect(plan.departure, isNull);
      expect(plan.problem, PlanProblem.noBikes);
      expect(plan.arrival!.station.number, 2);
      expect(plan.total, isNull);
      expect(plan.walkIsBetter, isTrue);
    });

    test('no dock anywhere near the destination', () {
      final plan = planTrip(
        stations: [station(1, at: east(from, 100), mechanical: 2)],
        from: from,
        to: to,
      );
      expect(plan.problem, PlanProblem.noDocks);
      expect(plan.arrival, isNull);
    });

    test('offers two alternatives per end, nearest first, without the chosen one', () {
      final plan = planTrip(
        stations: [
          for (var i = 0; i < 5; i++)
            station(10 + i, at: east(from, 100.0 + 50 * i), mechanical: 5),
          for (var i = 0; i < 5; i++) station(20 + i, at: east(from, 2950.0 - 50 * i), docks: 5),
        ],
        from: from,
        to: to,
      );
      expect(plan.departure!.station.number, 10);
      expect(plan.otherDepartures.map((s) => s.station.number), [11, 12]);
      expect(plan.arrival!.station.number, 20);
      expect(plan.otherArrivals.map((s) => s.station.number), [21, 22]);
    });
  });

  group('checkArrival', () {
    final dest = to;

    test('fine while docks remain above the margin', () {
      final check = checkArrival(
        arrival: 1,
        stations: [station(1, at: east(from, 2950), docks: 5)],
        destination: dest,
      );
      expect(check.status, ArrivalStatus.ok);
      expect(check.alternative, isNull);
    });

    test('tight: still possible, an alternative is proposed', () {
      final check = checkArrival(
        arrival: 1,
        stations: [
          station(1, at: east(from, 2950), docks: 1),
          station(2, at: east(from, 2800), docks: 7),
        ],
        destination: dest,
      );
      expect(check.status, ArrivalStatus.tight);
      expect(check.alternative!.station.number, 2);
    });

    test('full or closed: the nearest station with docks takes over', () {
      final full = checkArrival(
        arrival: 1,
        stations: [
          station(1, at: east(from, 2950), docks: 0),
          station(2, at: east(from, 2500), docks: 3),
          station(3, at: east(from, 3100), docks: 2),
        ],
        destination: dest,
      );
      expect(full.status, ArrivalStatus.full);
      expect(full.alternative!.station.number, 3);

      final closed = checkArrival(
        arrival: 1,
        stations: [
          station(1, at: east(from, 2950), docks: 5, open: false),
          station(2, at: east(from, 2500), docks: 3),
        ],
        destination: dest,
      );
      expect(closed.status, ArrivalStatus.closed);
      expect(closed.alternative!.station.number, 2);
    });

    test('a group needs a dock each: too few is full, and the alternative has enough', () {
      final check = checkArrival(
        arrival: 1,
        stations: [
          station(1, at: east(from, 2950), docks: 2),
          station(2, at: east(from, 3000), docks: 2),
          station(3, at: east(from, 2600), docks: 6),
        ],
        destination: dest,
        riders: 3,
      );
      expect(check.status, ArrivalStatus.full);
      expect(check.alternative!.station.number, 3);

      final tight = checkArrival(
        arrival: 1,
        stations: [station(1, at: east(from, 2950), docks: 4)],
        destination: dest,
        riders: 3,
      );
      expect(tight.status, ArrivalStatus.tight);
    });

    test('the station vanished from the data', () {
      final check = checkArrival(
        arrival: 9,
        stations: [station(2, at: dest, docks: 3)],
        destination: dest,
      );
      expect(check.status, ArrivalStatus.closed);
      expect(check.alternative!.station.number, 2);
    });
  });
}
