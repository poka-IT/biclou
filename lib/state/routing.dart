import 'dart:async';

import 'package:dio/dio.dart';
import 'package:latlong2/latlong.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../data/geo/street_router.dart';
import 'environment.dart';

part 'routing.g.dart';

/// Routes along the streets (FOSSGIS OSRM, docs/api.md §11.3), identified
/// as `Biclou/<version>` and nothing more.
// keepAlive: service singleton, owns its connections and the server's pace
// of one request a second.
@Riverpod(keepAlive: true)
StreetRouter streetRouter(Ref ref) => StreetRouter(
  userAgent: 'Biclou/${ref.watch(appEnvironmentProvider).appVersion}',
  adapter: ref.watch(httpStackProvider).adapter(),
);

/// One leg of a trip: walked or ridden between two points.
typedef RouteLeg = ({TravelMode mode, LatLng from, LatLng to});

/// A computed route stays this long after the last screen showing it
/// closes: going back and forth between alternatives asks nothing again.
const routeKeptFor = Duration(minutes: 10);

/// The street route of [leg]. A failure is not kept: the next screen that
/// asks tries again. Callers draw the straight line meanwhile.
@riverpod
Future<StreetRoute> streetRoute(Ref ref, RouteLeg leg) async {
  final cancel = CancelToken();
  ref.onDispose(cancel.cancel);
  final route = await ref
      .watch(streetRouterProvider)
      .route(leg.from, leg.to, leg.mode, cancel: cancel);
  if (!ref.mounted) return route;
  final link = ref.keepAlive();
  final timer = Timer(routeKeptFor, link.close);
  ref.onDispose(timer.cancel);
  return route;
}

/// [p] at 4 decimals (about 10 m): a leg from the user's position is asked
/// again only after a real move, and the server gets no finer position than
/// a route needs.
LatLng routePoint(LatLng p) =>
    LatLng((p.latitude * 1e4).roundToDouble() / 1e4, (p.longitude * 1e4).roundToDouble() / 1e4);
