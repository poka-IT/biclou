import 'package:clock/clock.dart';
import 'package:collection/collection.dart';

import '../core/error/failure.dart';
import '../data/stations/station.dart';

/// A station catalogue (v4) and the moment it was fetched.
final class Catalog {
  const Catalog(this.stations, this.fetchedAt, {this.fromCache = false});
  final List<Station> stations;
  final DateTime fetchedAt;
  final bool fromCache;
}

/// What the map shows: the best catalogue available with the freshest
/// counts applied, plus what the UI needs to say how fresh and reliable
/// that is.
final class StationsView {
  const StationsView({
    required this.stations,
    required this.dataAt,
    required this.fromCache,
    required this.liveOk,
    this.error,
  });

  static const empty = StationsView(stations: [], dataAt: null, fromCache: false, liveOk: false);

  /// Counts older than this are flagged in the UI.
  static const staleAfter = Duration(minutes: 3);

  /// Public stations (test furniture removed).
  final List<Station> stations;

  /// Age reference of the counts shown.
  final DateTime? dataAt;

  /// Only the disk cache answered so far.
  final bool fromCache;

  /// The live feed answered on its last attempt.
  final bool liveOk;

  /// The last failure of the sources, if any.
  final AppFailure? error;

  bool get isEmpty => stations.isEmpty;

  Station? byNumber(int number) => stations.firstWhereOrNull((s) => s.number == number);

  Duration? get age => dataAt == null ? null : clock.now().toUtc().difference(dataAt!.toUtc());

  bool get isStale => (age ?? Duration.zero) > staleAfter;
}

/// A live feed older than the catalogue by more than this is not applied.
const _liveTolerance = Duration(minutes: 5);

/// Merges the sources of station data: the catalogue saved on disk
/// ([cached]), the catalogue from the network ([network]), the GBFS live
/// counts ([live]) and the GBFS card terminals ([terminals]), which add to
/// the v4 `paymentTerminal` flag. Errors are those of the last attempt of
/// the catalogue and the live feed.
StationsView mergeStations({
  Catalog? cached,
  Catalog? network,
  LiveFeed? live,
  Set<int>? terminals,
  Object? networkError,
  Object? liveError,
}) {
  final catalog = network ?? cached;
  if (catalog == null) {
    final err = networkError ?? liveError;
    return StationsView(
      stations: const [],
      dataAt: null,
      fromCache: false,
      liveOk: false,
      error: err == null ? null : AppFailure.from(err),
    );
  }
  final useLive =
      live != null && live.updatedAt.isAfter(catalog.fetchedAt.toUtc().subtract(_liveTolerance));
  Station current(Station s) {
    final l = useLive ? live.byNumber[s.number] : null;
    final counted = l == null ? s : s.withLive(l);
    final terminal = !counted.paymentTerminal && (terminals?.contains(s.number) ?? false);
    return terminal ? counted.withPaymentTerminal() : counted;
  }

  final stations = [
    for (final s in catalog.stations)
      if (!s.isTest) current(s),
  ];
  final err = liveError ?? networkError;
  return StationsView(
    stations: stations,
    dataAt: useLive ? live.updatedAt : catalog.fetchedAt,
    fromCache: network == null && catalog.fromCache && !useLive,
    liveOk: live != null && liveError == null,
    error: err == null ? null : AppFailure.from(err),
  );
}
