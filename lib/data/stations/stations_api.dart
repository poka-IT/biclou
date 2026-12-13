import '../../core/json.dart';
import '../../core/log/log.dart';
import '../api/api_client.dart';
import '../contract/contract.dart';
import 'bike.dart';
import 'station.dart';

/// Contracts, stations and bikes: everything readable with the client token
/// alone (docs/api.md §5.2, §5.3, §5.4). The shape of each request is its
/// route in [Routes].
class StationsApi {
  const StationsApi(this._api);

  final ApiClient _api;

  /// Raw list of contracts, as cached on disk.
  Future<List<Object?>> contractsRaw() =>
      _api.read(Routes.contracts.at(), parse: (json) => json is List ? json : const []);

  /// Raw v4 station catalogue of a contract, as cached on disk.
  Future<List<Object?>> stationsRaw(String contract) => _api.read(
    Routes.stations.at({'contract': contract}),
    parse: (json) => json is List ? json : const [],
  );

  /// GBFS v3 live status (no authentication, refreshed every 5 s upstream).
  Future<LiveFeed> live(String contract) => _api.read(
    Routes.gbfsStatus.at({'contract': contract}),
    parse: (json) => LiveFeed.fromJson(json is Map ? json.cast<String, Object?>() : const {}),
  );

  /// Stations with a card payment terminal, from the GBFS v3 station
  /// information (no authentication, `ttl` 300 s upstream).
  Future<Set<int>> cardTerminals(String contract) =>
      _api.read(Routes.gbfsInformation.at({'contract': contract}), parse: parseCardTerminals);

  /// Bikes docked at a station, with `id` and `isReserved` (bikes v4).
  /// `/stations/{n}/bikes` answers 406 in bikes v4 and 403 to the client
  /// token in plain JSON (docs/api.md §5.3).
  Future<List<Bike>> bikes(String contract, int station) => _api.read(
    Routes.bikes.at({'contract': contract}),
    query: {'stationNumber': station},
    parse: (json) => parseList(json, Bike.fromJson, 'bike'),
  );

  /// One station, fresh (used after a trip to confirm a return).
  Future<Station?> station(String contract, int number) => _api.read(
    Routes.station.at({'contract': contract, 'number': number}),
    parse: (json) => json is Map ? Station.fromJson(json.cast<String, Object?>()) : null,
  );
}

List<Contract> parseContracts(List<Object?> raw) => parseList(
  raw,
  (j) => Contract.fromJson(j),
  'contract',
).where((c) => c.name.isNotEmpty).toList();

List<Station> parseStations(List<Object?> raw) => parseList(raw, Station.fromJson, 'station');

/// Parses a list item by item: one bad item is logged and skipped, the rest
/// of the list survives.
List<T> parseList<T>(Object? json, T? Function(Json) parse, String what) {
  if (json is! List) return const [];
  final out = <T>[];
  var skipped = 0;
  for (final item in json) {
    if (item is! Map) {
      skipped++;
      continue;
    }
    try {
      final v = parse(item.cast<String, Object?>());
      if (v == null) {
        skipped++;
      } else {
        out.add(v);
      }
    } catch (e, st) {
      skipped++;
      if (skipped <= 3) log.w('parse', '$what skipped', error: e, stack: st);
    }
  }
  if (skipped > 0) log.i('parse', '$skipped $what item(s) skipped', {'kept': out.length});
  return out;
}
