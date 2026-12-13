import 'package:biclou/core/kv_store.dart';
import 'package:biclou/core/pref_keys.dart';
import 'package:biclou/data/contract/contract.dart';
import 'package:biclou/features/account/routes.dart';
import 'package:biclou/features/login/routes.dart';
import 'package:biclou/l10n/generated/app_localizations.dart';
import 'package:biclou/state/city.dart';
import 'package:biclou/ui/theme/theme.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fakes.dart';
import 'fakes.dart';

/// A page standing for a route of another feature: shows its path.
class RouteProbe extends StatelessWidget {
  const RouteProbe(this.path, {super.key});

  final String path;

  @override
  Widget build(BuildContext context) => Scaffold(body: Text('route $path'));
}

/// Pumps the account and login routes at [location] for [contract], with
/// the in-memory seams, [overrides] (usually [accountOverrides]) and
/// [prefs]. Other features' routes are [RouteProbe]s.
Future<GoRouter> pumpAccount(
  WidgetTester tester, {
  required String location,
  Contract? contract,
  List<Override> overrides = const [],
  Map<String, String> prefs = const {},
  List<RouteBase> extra = const [],
}) async {
  final city = contract ?? testContract();
  addTearDown(() => tester.pump(const Duration(seconds: 2)));
  final router = GoRouter(
    initialLocation: location,
    routes: [
      ...accountRoutes,
      ...loginRoutes,
      for (final p in ['/city', '/offers', '/activity', '/map'])
        GoRoute(path: p, builder: (_, _) => RouteProbe(p)),
      ...extra,
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...testOverrides(prefs: MemoryKeyValueStore({PrefKeys.city: city.name, ...prefs})),
        currentContractProvider.overrideWithValue(city),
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
  return router;
}

/// Account overrides with the default fakes, for screens that only need a
/// signed-in session.
List<Override> signedIn({FakeAccountApi? api, FakeContentApi? content}) =>
    accountOverrides(api: api, content: content ?? FakeContentApi());
