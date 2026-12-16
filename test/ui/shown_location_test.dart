import 'dart:async';

import 'package:biclou/ui/shown_location.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// A page that shows its path.
class _Page extends StatelessWidget {
  const _Page(this.path);

  final String path;

  @override
  Widget build(BuildContext context) => Scaffold(body: Text('page $path'));
}

Future<GoRouter> _pump(WidgetTester tester) async {
  final router = GoRouter(
    initialLocation: '/map',
    routes: [
      for (final p in ['/map', '/ride', '/ride/end/:id'])
        GoRoute(path: p, builder: (_, state) => _Page(state.uri.path)),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(MaterialApp.router(routerConfig: router));
  await tester.pumpAndSettle();
  return router;
}

void main() {
  testWidgets('shownLocation is the pushed page; go_router keeps the base location', (
    tester,
  ) async {
    final router = await _pump(tester);
    unawaited(router.push('/ride'));
    await tester.pumpAndSettle();

    // What the ride end and the nav log used to read (2026-12-15: two end
    // screens stacked, every pushed page logged as /map).
    expect(router.routerDelegate.currentConfiguration.uri.path, '/map');
    expect(shownLocation(router).path, '/ride');

    unawaited(router.pushReplacement('/ride/end/trip-1'));
    await tester.pumpAndSettle();
    expect(shownLocation(router).path, '/ride/end/trip-1');
    expect(find.text('page /ride/end/trip-1'), findsOneWidget);

    router.pop();
    await tester.pumpAndSettle();
    expect(shownLocation(router).path, '/map');
  });

  testWidgets('shownLocation keeps the query of the base location', (tester) async {
    final router = await _pump(tester);
    router.go('/map?station=7');
    await tester.pumpAndSettle();
    expect(shownLocation(router).toString(), '/map?station=7');
  });
}
