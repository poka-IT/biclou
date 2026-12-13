import 'package:biclou/core/geo.dart';
import 'package:biclou/domain/docking.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/builders.dart';

void main() {
  group('dockingHint', () {
    test('no station: nothing to show', () {
      final h = dockingHint(const [], capitole);
      expect(h.nearest, isNull);
      expect(h.nearestFree, isNull);
    });

    test('the closest station takes the bike: one station, both roles', () {
      final h = dockingHint([
        station(1, at: east(capitole, 120), docks: 5),
        station(2, at: east(capitole, 400), docks: 9),
      ], capitole);
      expect(h.nearest!.station.number, 1);
      expect(h.nearestFree!.station.number, 1);
      expect(h.nearestTakesBike, isTrue);
    });

    test('the closest station is full: it stays the magnet, the next free one is named', () {
      final h = dockingHint([
        station(1, at: east(capitole, 80), docks: 0, mechanical: 20),
        station(2, at: north(capitole, 300), docks: 4),
        station(3, at: east(capitole, 900), docks: 30),
      ], capitole);
      expect(h.nearest!.station.number, 1);
      expect(h.nearest!.metres, closeTo(80, 1));
      expect(h.nearestFree!.station.number, 2);
      expect(h.nearestFree!.station.stands, 4);
      expect(h.nearestTakesBike, isFalse);
    });

    test('a closed station or one that refuses returns is skipped for docking', () {
      final h = dockingHint([
        station(1, at: east(capitole, 50), docks: 10, open: false),
        station(2, at: east(capitole, 100), docks: 10, returning: false),
        station(3, at: east(capitole, 200), docks: 1),
      ], capitole);
      expect(h.nearest!.station.number, 1);
      expect(h.nearestFree!.station.number, 3);
    });

    // The GBFS keeps returns open on a disconnected station (docs/api.md §7.1).
    test('a disconnected station that still accepts returns counts', () {
      final h = dockingHint([
        station(1, at: east(capitole, 50), docks: 3, connected: false),
      ], capitole);
      expect(h.nearestFree!.station.number, 1);
    });

    test('no free dock anywhere', () {
      final h = dockingHint([station(1, at: east(capitole, 50), docks: 0)], capitole);
      expect(h.nearest, isNotNull);
      expect(h.nearestFree, isNull);
    });
  });

  group('arriving', () {
    test('within the approach distance of the closest station', () {
      final h = dockingHint([station(1, at: east(capitole, 80), docks: 5)], capitole);
      expect(h.arriving, isTrue);
      expect(h.dockingHere, isTrue, reason: 'it takes the bike: time to dock');
    });

    test('farther: still on the way', () {
      final h = dockingHint([station(1, at: east(capitole, 250), docks: 5)], capitole);
      expect(h.arriving, isFalse);
      expect(h.dockingHere, isFalse);
    });

    test('arriving at a full station: not the place to dock', () {
      final h = dockingHint([
        station(1, at: east(capitole, 50), docks: 0),
        station(2, at: east(capitole, 400), docks: 4),
      ], capitole);
      expect(h.arriving, isTrue);
      expect(h.dockingHere, isFalse);
    });

    test('no station: not arriving', () {
      expect(dockingHint(const [], capitole).arriving, isFalse);
    });
  });

  group('docking figures', () {
    test('a station with two free docks or fewer is tight', () {
      expect(isTight(station(1, docks: 2)), isTrue);
      expect(isTight(station(1, docks: 3)), isFalse);
    });

    test('ride time from the straight-line distance', () {
      final h = dockingHint([station(1, at: east(capitole, 840), docks: 5)], capitole);
      expect(rideTime(h.nearest!), cyclingTime(h.nearest!.metres));
    });
  });
}
