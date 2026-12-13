import 'package:go_router/go_router.dart';

import '../city/city_scoped.dart';
import 'plan_route_screen.dart';
import 'plan_search_screen.dart';

/// Routes of the trip planner. Owned by the plan feature.
///
/// `/plan` is "Où allez-vous ?"; `/plan/route` the advised trip, stacked on
/// it so that going back keeps what was typed.
final planRoutes = <RouteBase>[
  GoRoute(
    path: '/plan',
    builder: (_, _) => CityScoped(builder: (contract) => PlanSearchScreen(contract: contract)),
    routes: [
      GoRoute(
        path: 'route',
        builder: (_, _) => CityScoped(builder: (contract) => PlanRouteScreen(contract: contract)),
      ),
    ],
  ),
];
