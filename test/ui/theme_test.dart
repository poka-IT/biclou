import 'package:biclou/ui/theme/theme.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  // A snapshot taken while the app has no surface (a route pushed in the
  // background) crashed the raster thread: Impeller GLES, SIGSEGV after
  // "call to OpenGL ES API with no current context", stack through
  // `CreateSnapshotSurface` (2026-12-14, emulator; symbolized 2026-12-16).
  testWidgets('Android page transitions animate the pages, never a snapshot', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigator,
        theme: buildTheme(),
        home: const Scaffold(body: Text('first')),
      ),
    );
    navigator.currentState!.push(
      MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text('second'))),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    final snapshots = tester.widgetList<SnapshotWidget>(find.byType(SnapshotWidget)).toList();
    expect(snapshots, isNotEmpty, reason: 'the transition is under way');
    expect(snapshots.where((s) => s.controller.allowSnapshotting), isEmpty);
    await tester.pumpAndSettle();
  });
}
