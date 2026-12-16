import 'package:biclou/data/stations/station.dart';
import 'package:biclou/domain/map_filter.dart';
import 'package:biclou/features/map/station_marker.dart';
import 'package:biclou/ui/theme/tokens.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/builders.dart';

void main() {
  Future<Color?> countColor(WidgetTester tester, Station s, MapFilter filter) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: StationBubble(station: s, filter: filter, selected: false, onTap: () {}),
        ),
      ),
    );
    return tester.widget<Text>(find.text('${filter.countFor(s)}')).style!.color;
  }

  testWidgets('bikes: a station with electric bikes only is counted in the electric colour', (
    tester,
  ) async {
    expect(await countColor(tester, station(1, electrical: 2), MapFilter.bikes), Palette.electric);
    expect(
      await countColor(tester, station(2, mechanical: 1, electrical: 2), MapFilter.bikes),
      Palette.mechanical,
    );
    expect(
      await countColor(tester, station(3, mechanical: 4), MapFilter.bikes),
      Palette.mechanical,
    );
    expect(await countColor(tester, station(4, electrical: 3), MapFilter.docks), Palette.muted);
  });
}
