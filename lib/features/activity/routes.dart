import 'package:go_router/go_router.dart';

import '../city/city_scoped.dart';
import 'activity_screen.dart';
import 'stats_screen.dart';

/// Routes of the activity tab (branch 2 of the shell). Owned by the
/// activity feature; sub-screens go under `/activity/...` as child routes.
final activityRoutes = <RouteBase>[
  GoRoute(
    path: '/activity',
    builder: (_, _) => CityScoped(builder: (contract) => ActivityScreen(contract: contract)),
    routes: [
      GoRoute(
        path: 'stats',
        builder: (_, _) => CityScoped(builder: (contract) => StatsScreen(contract: contract)),
      ),
    ],
  ),
];
