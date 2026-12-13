import 'package:latlong2/latlong.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'plan.g.dart';

/// A trip the user started from the planner: where they go and the station
/// chosen to leave the bike at.
final class ActivePlan {
  const ActivePlan({
    required this.contract,
    required this.destination,
    required this.destinationLabel,
    required this.arrivalStation,
    this.departureStation,
    this.riders = 1,
  });

  /// Bikes taken together: the arrival needs a dock for each.
  final int riders;

  final String contract;
  final LatLng destination;

  /// What the user searched ("Gare Matabiau", an address).
  final String destinationLabel;

  /// Station number planned for the return; the ride screen watches it
  /// (`checkArrival`, lib/domain/planner.dart) and proposes another one
  /// when it fills up.
  final int arrivalStation;
  final int? departureStation;

  ActivePlan withArrival(int station) => ActivePlan(
    contract: contract,
    destination: destination,
    destinationLabel: destinationLabel,
    arrivalStation: station,
    departureStation: departureStation,
    riders: riders,
  );
}

/// The trip in progress from the planner, shared by the planner (writes it)
/// and the ride screens (read it, may move the arrival). Kept in memory for
/// the session only.
// keepAlive: survives the navigation between the planner and the ride.
@Riverpod(keepAlive: true)
class ActivePlanController extends _$ActivePlanController {
  @override
  ActivePlan? build() => null;

  void start(ActivePlan plan) => state = plan;

  void moveArrival(int station) {
    final p = state;
    if (p != null) state = p.withArrival(station);
  }

  void clear() => state = null;
}
