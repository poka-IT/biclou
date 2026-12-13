import '../core/error/failure.dart';
import '../data/stations/station.dart';
import 'stations_view.dart';

/// Level of trust in what the map shows.
enum HealthLevel {
  ok,
  cached,
  stale,
  offline,
  serviceDown,
  maintenance,

  /// No station is in service and some are closed: the operator's data
  /// says the whole network is shut (Mulhouse, Nantes, Cergy, Vilnius and
  /// Lillestrøm on 2026-12-13, docs/api.md §5.3).
  noService,
  degraded,
}

/// The state of the city's network and of our link to it, so the map can
/// say whether a problem is the phone's, the operator's servers', or the
/// stations' themselves.
final class ServiceHealth {
  const ServiceHealth({
    required this.level,
    required this.total,
    required this.offline,
    required this.closed,
    this.dataAt,
    this.failure,
  });

  final HealthLevel level;
  final int total;

  /// Stations that do not talk to the servers.
  final int offline;

  /// Stations closed or in maintenance.
  final int closed;
  final DateTime? dataAt;
  final AppFailure? failure;
}

/// Share of unusable stations above which the network is called degraded,
/// on networks of more than [_degradedMinStations] stations.
const _degradedShare = 0.15;
const _degradedMinStations = 20;

ServiceHealth assessHealth(StationsView view, {required bool contractInMaintenance}) {
  var offline = 0;
  var closed = 0;
  for (final s in view.stations) {
    switch (s.state) {
      case StationState.offline:
        offline++;
      case StationState.closed:
      case StationState.maintenance:
        closed++;
      case StationState.ok:
        break;
    }
  }
  final total = view.stations.length;
  final failure = view.error;
  final level = switch (view) {
    _ when contractInMaintenance => HealthLevel.maintenance,
    _ when failure != null && (view.isStale || view.isEmpty) =>
      failure.isNetwork ? HealthLevel.offline : HealthLevel.serviceDown,
    StationsView(fromCache: true) => HealthLevel.cached,
    StationsView(isStale: true) => HealthLevel.stale,
    _ when total > 0 && closed > 0 && offline + closed == total => HealthLevel.noService,
    _ when total > _degradedMinStations && (offline + closed) / total > _degradedShare =>
      HealthLevel.degraded,
    _ => HealthLevel.ok,
  };
  return ServiceHealth(
    level: level,
    total: total,
    offline: offline,
    closed: closed,
    dataAt: view.dataAt,
    failure: failure,
  );
}
