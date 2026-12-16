import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../core/log/log.dart';
import '../features/account/routes.dart';
import '../features/activity/routes.dart';
import '../features/city/city_scoped.dart';
import '../features/city/city_screen.dart';
import '../features/login/routes.dart';
import '../features/map/map_screen.dart';
import '../features/news/routes.dart';
import '../features/offers/routes.dart';
import '../features/plan/routes.dart';
import '../features/ride/routes.dart';
import '../state/city.dart';
import '../ui/shown_location.dart';
import 'shell.dart';

part 'router.g.dart';

/// The app's routes. Each feature owns its list (`lib/features/*/routes.dart`);
/// this file only composes them. Built once; redirects re-run when the city
/// choice changes, through `refreshListenable`.
// keepAlive: the router must survive as long as the app.
@Riverpod(keepAlive: true)
GoRouter router(Ref ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(cityChoiceProvider, (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);

  final router = GoRouter(
    initialLocation: '/map',
    refreshListenable: refresh,
    debugLogDiagnostics: kDebugMode,
    redirect: (context, state) {
      final city = ref.read(cityChoiceProvider);
      if (city == null && state.matchedLocation != '/city') return '/city';
      // The home of the app: the ride screens leave with `go('/')`.
      if (state.uri.path == '/') return '/map';
      return null;
    },
    routes: [
      GoRoute(path: '/city', builder: (_, _) => const CityScreen()),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/map',
                // `?station=N`: open on that station (a bookmark, a link).
                builder: (_, state) => CityScoped(
                  builder: (contract) => MapScreen(
                    contract: contract,
                    focus: int.tryParse(state.uri.queryParameters['station'] ?? ''),
                  ),
                ),
              ),
            ],
          ),
          StatefulShellBranch(routes: activityRoutes),
          StatefulShellBranch(routes: offersRoutes),
          StatefulShellBranch(routes: accountRoutes),
        ],
      ),
      ...planRoutes,
      ...newsRoutes,
      ...rideRoutes,
      ...loginRoutes,
    ],
  );
  router.routerDelegate.addListener(() {
    log.i('nav', shownLocation(router).toString());
  });
  ref.onDispose(router.dispose);
  return router;
}
