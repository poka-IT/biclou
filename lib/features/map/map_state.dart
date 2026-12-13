import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/pref_keys.dart';
import '../../domain/docking.dart';
import '../../domain/health.dart';
import '../../domain/map_filter.dart';
import '../../domain/nearby.dart';
import '../../state/city.dart';
import '../../state/environment.dart';
import '../../state/location.dart';
import '../../state/ride.dart';
import '../../state/stations.dart';

export '../../domain/docking.dart' show DockingHint;
export '../../domain/health.dart' show HealthLevel, ServiceHealth;
export '../../domain/map_filter.dart' show MapFilter;
export '../../domain/nearby.dart' show NearbyStation;

part 'map_state.g.dart';

// State of the map screen. The rules (filters, distances, health) are pure
// functions of lib/domain; this file only wires them to the providers.

// keepAlive: a user preference kept across screens.
@Riverpod(keepAlive: true)
class MapFilterChoice extends _$MapFilterChoice {
  @override
  MapFilter build() {
    final raw = ref.watch(preferencesProvider).getString(PrefKeys.mapFilter);
    return MapFilter.values.firstWhereOrNull((f) => f.name == raw) ?? MapFilter.bikes;
  }

  void set(MapFilter f) {
    state = f;
    ref.read(preferencesProvider).setString(PrefKeys.mapFilter, f.name).ignore();
  }
}

/// The station the user tapped, by number. Null shows the nearest one.
@riverpod
class SelectedStation extends _$SelectedStation {
  @override
  int? build() => null;

  void select(int? number) => state = number;
}

/// The nearest usable station for the current filter, from the last fix.
@riverpod
NearbyStation? nearestStation(Ref ref, String contract) {
  final here = ref.watch(userLocationProvider.select((l) => l.value?.position));
  if (here == null) return null;
  final filter = ref.watch(mapFilterChoiceProvider);
  final stations = ref.watch(stationsProvider(contract).select((v) => v.stations));
  return nearestUsable(stations, here, filter);
}

/// Whether a ride is in progress: the map switches to its riding mode
/// (docks shown, camera following the rider, where to dock in the sheet).
@riverpod
bool riding(Ref ref) => ref.watch(currentRideProvider.select((r) => r.value != null));

/// During a ride, the closest station and the closest one with a free dock,
/// from the last fix ([dockingHint]). Null without a fix.
@riverpod
DockingHint? rideDocking(Ref ref, String contract) {
  final here = ref.watch(userLocationProvider.select((l) => l.value?.position));
  if (here == null) return null;
  final stations = ref.watch(stationsProvider(contract).select((v) => v.stations));
  return dockingHint(stations, here);
}

/// Trust in what the map shows, for the banner (see [assessHealth]).
@riverpod
ServiceHealth serviceHealth(Ref ref, String contract) {
  final view = ref.watch(stationsProvider(contract));
  final maintenance = ref.watch(currentContractProvider.select((c) => c?.inMaintenance ?? false));
  return assessHealth(view, contractInMaintenance: maintenance);
}

/// Whether a refresh of the map data is in flight.
@riverpod
bool mapRefreshing(Ref ref, String contract) =>
    ref.watch(liveFeedProvider(contract)).isLoading ||
    ref.watch(networkCatalogProvider(contract)).isLoading;
