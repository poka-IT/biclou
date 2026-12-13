import '../data/stations/station.dart';
import 'map_filter.dart';

/// A station pin projected on the screen, in logical pixels.
typedef ScreenPin = ({int id, double x, double y});

/// The pins that get a count bubble; the others are drawn as dots.
///
/// Greedy, in the order of [pins] (most useful first): a pin keeps its
/// bubble when its box overlaps no bubble already kept. Every box is
/// [width] × [height] and anchored the same way on its point, so two boxes
/// overlap when both gaps are below the box size. A grid of box-sized cells
/// keeps the work linear: an overlapping bubble can only sit in one of the
/// nine cells around.
Set<int> pinsWithRoom(List<ScreenPin> pins, {required double width, required double height}) {
  final kept = <int>{};
  final grid = <(int, int), List<ScreenPin>>{};
  for (final p in pins) {
    final cx = (p.x / width).floor();
    final cy = (p.y / height).floor();
    var free = true;
    search:
    for (var i = cx - 1; i <= cx + 1; i++) {
      for (var j = cy - 1; j <= cy + 1; j++) {
        for (final q in grid[(i, j)] ?? const <ScreenPin>[]) {
          if ((p.x - q.x).abs() < width && (p.y - q.y).abs() < height) {
            free = false;
            break search;
          }
        }
      }
    }
    if (free) {
      kept.add(p.id);
      (grid[(cx, cy)] ??= []).add(p);
    }
  }
  return kept;
}

/// The order in which pins claim room on the map: the [selected] station,
/// then the stations useful for [filter] now, those with the most to offer
/// first. Ties keep the order of the station numbers, so that a refresh
/// does not swap two equal pins.
List<Station> byPinPriority(Iterable<Station> stations, MapFilter filter, {int? selected}) {
  int rank(Station s) => s.number == selected
      ? 0
      : filter.usable(s)
      ? 1
      : 2;
  return [...stations]..sort((a, b) {
    final byRank = rank(a).compareTo(rank(b));
    if (byRank != 0) return byRank;
    final byCount = filter.countFor(b).compareTo(filter.countFor(a));
    if (byCount != 0) return byCount;
    return a.number.compareTo(b.number);
  });
}
