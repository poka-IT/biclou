import 'package:biclou/domain/planner.dart';
import 'package:biclou/features/plan/plan_map.dart';
import 'package:biclou/l10n/generated/app_localizations.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/builders.dart';
import '../../support/fakes.dart';

void main() {
  testWidgets('the destination stays visible over the arrival station next to it', (tester) async {
    final to = north(capitole, 1500);
    final plan = TripPlan(
      departure: PlanStop(
        station(1, at: east(capitole, 80)),
        metres: 80,
        available: 4,
        tight: false,
      ),
      arrival: PlanStop(station(2, at: east(to, 15)), metres: 15, available: 6, tight: false),
      otherDepartures: const [],
      otherArrivals: const [],
      walkOnly: const Duration(minutes: 20),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: testOverrides(),
        child: MaterialApp(
          localizationsDelegates: L10n.localizationsDelegates,
          supportedLocales: L10n.supportedLocales,
          home: PlanMap(from: capitole, to: to, plan: plan, bike: BikeChoice.any, fromHere: true),
        ),
      ),
    );
    final markers = tester.widget<MarkerLayer>(find.byType(MarkerLayer)).markers;
    final destination = markers.singleWhere((m) => m.key == const Key('plan.destination'));
    expect(markers.last, same(destination), reason: 'painted last, over the station pins');
    expect(destination.point, to);
    expect(
      destination.alignment ?? Alignment.center,
      Alignment.center,
      reason: 'centred on the point: it covers the tip of a pin, never its count',
    );
  });
}
