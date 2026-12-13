import 'package:biclou/domain/map_declutter.dart';
import 'package:biclou/domain/map_filter.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/builders.dart';

void main() {
  group('pinsWithRoom', () {
    Set<int> room(List<ScreenPin> pins) => pinsWithRoom(pins, width: 44, height: 42);

    test('pins apart all get a bubble', () {
      expect(room([(id: 1, x: 0, y: 0), (id: 2, x: 100, y: 0), (id: 3, x: 0, y: 100)]), {1, 2, 3});
    });

    test('of two overlapping pins, the first in the list keeps its bubble', () {
      expect(room([(id: 1, x: 0, y: 0), (id: 2, x: 20, y: 10)]), {1});
      expect(room([(id: 2, x: 20, y: 10), (id: 1, x: 0, y: 0)]), {2});
    });

    test('overlap needs both gaps below the box: side by side or stacked is room', () {
      expect(room([(id: 1, x: 0, y: 0), (id: 2, x: 44, y: 0)]), {1, 2});
      expect(room([(id: 1, x: 0, y: 0), (id: 2, x: 10, y: 42)]), {1, 2});
      expect(room([(id: 1, x: 0, y: 0), (id: 2, x: 43.9, y: 41.9)]), {1});
    });

    test('only kept bubbles take room: a dropped pin blocks nobody', () {
      // 2 overlaps 1 and is dropped; 3 overlaps 2 only, so it keeps its bubble.
      expect(room([(id: 1, x: 0, y: 0), (id: 2, x: 30, y: 0), (id: 3, x: 60, y: 0)]), {1, 3});
    });

    test('negative coordinates (pins left of or above the screen) work the same', () {
      expect(room([(id: 1, x: -10, y: -10), (id: 2, x: 5, y: 5), (id: 3, x: -100, y: -10)]), {
        1,
        3,
      });
    });

    test('a thousand pins on a grid: linear work, every other column kept', () {
      final pins = [
        for (var i = 0; i < 1000; i++) (id: i, x: (i % 40) * 30.0, y: (i ~/ 40) * 50.0),
      ];
      final kept = room(pins);
      expect(kept, hasLength(500));
      expect(kept.every((id) => id.isEven), isTrue);
    });
  });

  group('byPinPriority', () {
    test('the selected station first, then the useful ones, the fullest first', () {
      final empty = station(1);
      final few = station(2, mechanical: 2);
      final many = station(3, mechanical: 9);
      final closed = station(4, mechanical: 12, open: false);
      final ordered = byPinPriority([empty, few, many, closed], MapFilter.bikes, selected: 1);
      expect(ordered.map((s) => s.number), [1, 3, 2, 4]);
    });

    test('counts what the filter counts: docks while riding', () {
      final ordered = byPinPriority([
        station(1, mechanical: 10, docks: 1),
        station(2, docks: 8),
        station(3, mechanical: 3),
      ], MapFilter.docks);
      expect(ordered.map((s) => s.number), [2, 1, 3]);
    });

    test('equal stations keep the order of their numbers, so pins do not swap', () {
      final ordered = byPinPriority([
        station(7, mechanical: 4),
        station(3, mechanical: 4),
        station(5, mechanical: 4),
      ], MapFilter.bikes);
      expect(ordered.map((s) => s.number), [3, 5, 7]);
    });
  });
}
