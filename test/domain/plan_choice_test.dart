import 'package:biclou/domain/plan_choice.dart';
import 'package:biclou/domain/planner.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/builders.dart';

void main() {
  const from = capitole;
  final to = east(capitole, 3000);

  final stations = [
    station(1, at: east(from, 100), mechanical: 6),
    station(2, at: east(from, 250), mechanical: 4, electrical: 1),
    station(3, at: east(from, 400), mechanical: 5),
    station(4, at: east(from, 600), electrical: 3),
    station(11, at: east(from, 2950), docks: 8),
    station(12, at: east(from, 2800), docks: 6),
    station(13, at: east(from, 3300), docks: 5),
  ];

  List<int> numbers(List<PlanStop> stops) => [for (final s in stops) s.station.number];

  group('planWithChoice', () {
    test('without a choice, the planner decides', () {
      final plan = planWithChoice(stations: stations, from: from, to: to);
      final reference = planTrip(stations: stations, from: from, to: to);
      expect(plan.departure!.station.number, reference.departure!.station.number);
      expect(plan.arrival!.station.number, reference.arrival!.station.number);
      expect(numbers(plan.otherDepartures), numbers(reference.otherDepartures));
    });

    test('a chosen departure replaces the advised one, which becomes an alternative', () {
      final plan = planWithChoice(stations: stations, from: from, to: to, departure: 3);
      expect(plan.departure!.station.number, 3);
      expect(plan.departure!.metres, closeTo(400, 2));
      expect(plan.departure!.available, 5);
      expect(numbers(plan.otherDepartures), [1, 2]);
      expect(plan.arrival!.station.number, 11);
    });

    test('a chosen arrival replaces the advised one', () {
      final plan = planWithChoice(stations: stations, from: from, to: to, arrival: 13);
      expect(plan.arrival!.station.number, 13);
      expect(plan.arrival!.available, 5);
      expect(numbers(plan.otherArrivals), [11, 12]);
      expect(plan.ride, isNotNull);
    });

    test('a chosen station that no longer serves is dropped', () {
      final plan = planWithChoice(
        stations: [
          for (final s in stations)
            if (s.number == 3) station(3, at: east(from, 400)) else s,
        ],
        from: from,
        to: to,
        departure: 3,
      );
      expect(plan.departure!.station.number, 1);
    });

    test('the chosen departure respects the bike kind', () {
      final plan = planWithChoice(
        stations: stations,
        from: from,
        to: to,
        options: const PlanOptions(bike: BikeChoice.electric),
        departure: 3,
      );
      expect(plan.departure!.station.number, isNot(3));
      expect(plan.departure!.available, greaterThan(0));
    });

    test('a chosen station needs a bike and a dock for each rider', () {
      final plan = planWithChoice(
        stations: stations,
        from: from,
        to: to,
        options: const PlanOptions(riders: 5),
        departure: 2, // 4 mechanical + 1 electric: 5 bikes, fits
        arrival: 12, // 6 docks, fits
      );
      expect(plan.departure!.station.number, 2);
      expect(plan.arrival!.station.number, 12);
      final six = planWithChoice(
        stations: stations,
        from: from,
        to: to,
        options: const PlanOptions(riders: 6),
        departure: 2,
        arrival: 13, // 5 docks: too few
      );
      expect(six.departure!.station.number, 1);
      expect(six.arrival!.station.number, 11);
    });

    test('departure and arrival are never the same station', () {
      final both = station(20, at: east(from, 2900), mechanical: 3, docks: 4);
      final plan = planWithChoice(
        stations: [...stations, both],
        from: from,
        to: to,
        departure: 20,
        arrival: 20,
      );
      expect(plan.departure!.station.number, 20);
      expect(plan.arrival!.station.number, isNot(20));
      expect(numbers(plan.otherArrivals), isNot(contains(20)));
    });

    test('a choice is marked tight with the planner margin', () {
      final plan = planWithChoice(
        stations: [
          ...stations,
          station(5, at: east(from, 500), mechanical: 1),
        ],
        from: from,
        to: to,
        departure: 5,
      );
      expect(plan.departure!.tight, isTrue);
    });
  });

  group('adviceFor', () {
    test('a good bike trip is advised', () {
      final plan = planTrip(stations: stations, from: from, to: to);
      expect(adviceFor(plan), PlanAdvice.bike);
    });

    test('walking is advised when it is as fast', () {
      final plan = planTrip(stations: stations, from: from, to: east(from, 300));
      expect(adviceFor(plan), PlanAdvice.walk);
    });

    test('no bike or no dock says so', () {
      final noBikes = planTrip(
        stations: [station(11, at: east(from, 2950), docks: 8)],
        from: from,
        to: to,
      );
      expect(adviceFor(noBikes), PlanAdvice.noBikes);
      final noDocks = planTrip(
        stations: [station(1, at: east(from, 100), mechanical: 6)],
        from: from,
        to: to,
      );
      expect(adviceFor(noDocks), PlanAdvice.noDocks);
    });
  });
}
