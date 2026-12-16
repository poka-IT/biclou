import 'package:go_router/go_router.dart';

/// The location of the page on top, a pushed one included. go_router keeps
/// the base location in `currentConfiguration.uri` after a push
/// (`RouteMatchList.push`, go_router 18.2): `/ride` pushed over the map
/// reads `/map` there.
Uri shownLocation(GoRouter router) {
  final config = router.routerDelegate.currentConfiguration;
  return config.isEmpty ? config.uri : router.state.uri;
}
