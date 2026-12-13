import 'package:go_router/go_router.dart';

import '../city/city_scoped.dart';
import 'news_screen.dart';

/// Routes of the news and station events. Owned by the news feature.
final newsRoutes = <RouteBase>[
  GoRoute(
    path: '/news',
    builder: (_, _) => CityScoped(builder: (contract) => NewsScreen(contract: contract)),
  ),
];
