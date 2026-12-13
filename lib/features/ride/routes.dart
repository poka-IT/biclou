import 'package:go_router/go_router.dart';

import '../../domain/planner.dart';
import '../city/city_scoped.dart';
import 'ride_end_screen.dart';
import 'ride_screen.dart';
import 'unlock_screen.dart';

/// Routes of unlocking, booking and riding. Owned by the ride feature.
///
/// - `/unlock/:station?bike=<number>`: opened from the station sheet of the
///   map (lib/features/map/map_screen.dart) with the bike the user tapped;
///   without `bike`, on the bike booked at this station. A [ReleaseAtOnce]
///   extra (a bike dragged right in the list) sends the unlock on opening
///   when nothing stops it.
/// - `/ride`: the ride in progress.
/// - `/ride/end/:tripId`: the end of a ride and its rating.
final rideRoutes = <RouteBase>[
  GoRoute(
    path: '/unlock/:station',
    builder: (_, state) => CityScoped(
      builder: (contract) => UnlockScreen(
        contract: contract,
        stationNumber: int.tryParse(state.pathParameters['station'] ?? '') ?? -1,
        bikeNumber: int.tryParse(state.uri.queryParameters['bike'] ?? ''),
        kind: BikeChoice.values.asNameMap()[state.uri.queryParameters['kind']] ?? BikeChoice.any,
        riders: (int.tryParse(state.uri.queryParameters['riders'] ?? '') ?? 1).clamp(1, maxRiders),
        friend: state.uri.queryParameters['friend'] == '1',
        releaseAtOnce: switch (state.extra) {
          final ReleaseAtOnce r => r,
          _ => null,
        },
      ),
    ),
  ),
  GoRoute(
    path: '/ride',
    builder: (_, _) => CityScoped(builder: (contract) => RideScreen(contract: contract)),
    routes: [
      GoRoute(
        path: 'end/:tripId',
        builder: (_, state) => CityScoped(
          builder: (contract) =>
              RideEndScreen(contract: contract, tripId: state.pathParameters['tripId'] ?? ''),
        ),
      ),
    ],
  ),
];
