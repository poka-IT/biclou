import 'package:biclou/domain/map_framing.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // A phone map view: 820 pt between the status bar and the tab bar, the
  // search bar and the filters down to 200, a station sheet from 560.
  const view = 820.0;
  const bars = 200.0;
  const sheet = 560.0;

  /// A count bubble: drawn above its point, tail tip on the station.
  const bubble = 58.0;

  /// Where the point lands, from the top of the view.
  double landing(double offset) => view / 2 + offset;

  group('focusOffsetY', () {
    test('puts the point in the middle of the view, the bubble just above', () {
      final dy = focusOffsetY(
        viewHeight: view,
        coveredTop: bars,
        coveredBottom: sheet,
        above: bubble,
      );
      expect(dy, 0);
      // 410 of 820: the bubble spans 352 to 410, clear of both covers.
      expect(landing(dy) - bubble, greaterThan(bars));
      expect(landing(dy), lessThan(sheet));
    });

    test('aims a little above the middle when asked', () {
      final dy = focusOffsetY(
        viewHeight: view,
        coveredTop: bars,
        coveredBottom: sheet,
        above: bubble,
        aim: 0.45,
      );
      expect(landing(dy), closeTo(369, 1e-9));
    });

    test('lowers the point when the bubble would reach under the bars', () {
      final dy = focusOffsetY(
        viewHeight: view,
        coveredTop: 380,
        coveredBottom: 700,
        above: bubble,
        gap: 8,
      );
      // Its top 8 pt below the bars.
      expect(landing(dy), 380 + 8 + bubble);
    });

    test('raises the point when the sheet reaches above the middle', () {
      final dy = focusOffsetY(
        viewHeight: view,
        coveredTop: bars,
        coveredBottom: 400,
        above: bubble,
        gap: 8,
      );
      expect(landing(dy), 400 - 8);
    });

    test('keeps a pin centred on its point whole above the sheet', () {
      // The position dot: 22 pt above and below its point.
      final dy = focusOffsetY(
        viewHeight: view,
        coveredTop: bars,
        coveredBottom: 420,
        above: 22,
        below: 22,
        gap: 8,
      );
      expect(landing(dy), 420 - 8 - 22);
    });

    test('without room for the pin, centres it between the covers', () {
      // Bars to 200, sheet from 250: the 58 pt bubble cannot fit with its
      // gaps, its box goes in the middle of the strip left.
      final dy = focusOffsetY(
        viewHeight: view,
        coveredTop: bars,
        coveredBottom: 250,
        above: bubble,
        gap: 8,
      );
      expect(landing(dy) - bubble / 2, 225);
    });

    test('a sheet covering the view leaves the point in the middle', () {
      final dy = focusOffsetY(viewHeight: view, coveredTop: bars, coveredBottom: 60, above: bubble);
      expect(dy, 0);
    });

    test('on a phone, the station lands between 42 and 46 % of the screen', () {
      // A 914 pt screen, the map above a 94 pt tab bar, the search bar
      // and the filters down to 196, the station sheet at rest 300 pt tall.
      const screen = 914.0;
      const mapView = screen - 94;
      final dy = focusOffsetY(
        viewHeight: mapView,
        coveredTop: 196,
        coveredBottom: mapView - 300,
        above: bubble,
      );
      expect((mapView / 2 + dy) / screen, inInclusiveRange(0.42, 0.46));
    });
  });
}
