import 'dart:typed_data';

import 'package:biclou/core/kv_store.dart';
import 'package:biclou/core/pref_keys.dart';
import 'package:biclou/features/activity/document_share.dart';
import 'package:biclou/l10n/generated/app_localizations.dart';
import 'package:biclou/ui/theme/theme.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../state/activity_fakes.dart';
import '../../support/fakes.dart';

/// Documents handed to the share sheet by the screen under test.
final class SharedDocs {
  final names = <String>[];
  final sizes = <int>[];

  Future<void> call(Uint8List bytes, String filename) async {
    names.add(filename);
    sizes.add(bytes.length);
  }
}

/// Pumps [routes] at [location] with the Toulouse city chosen, the seams
/// faked and the share sheet recorded in [shared]. A `/login` route
/// stands for the login screen.
Future<ProviderContainer> pumpRoutes(
  WidgetTester tester, {
  required String location,
  required List<RouteBase> routes,
  required List<Override> overrides,
  MemoryDiskCache? cache,
  KeyValueStore? prefs,
  SharedDocs? shared,
}) async {
  addTearDown(() => tester.pump(const Duration(seconds: 2)));
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final router = GoRouter(
    initialLocation: location,
    routes: [
      ...routes,
      GoRoute(
        path: '/login',
        builder: (_, _) => const Scaffold(body: Text('LOGIN')),
      ),
    ],
  );
  addTearDown(router.dispose);
  final store = prefs ?? MemoryKeyValueStore();
  await store.setString(PrefKeys.city, 'toulouse');
  final docs = shared ?? SharedDocs();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...seamOverrides(cache: cache ?? MemoryDiskCache(), prefs: store),
        documentSharerProvider.overrideWithValue(docs.call),
        ...overrides,
      ],
      retry: (_, _) => null,
      child: MaterialApp.router(
        routerConfig: router,
        theme: buildTheme(),
        locale: const Locale('fr'),
        supportedLocales: L10n.supportedLocales,
        localizationsDelegates: const [
          L10n.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
  await tester.pump();
  return ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));
}
