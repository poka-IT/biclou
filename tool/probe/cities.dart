// What the map shows in every city: for each contract, the v4 catalogue,
// the GBFS live feed and the GBFS card terminals go through the app's own
// parsing, merge (mergeStations) and health rule (assessHealth), and the
// probe prints the counts per station state, the health level, how many
// catalogue stations the live feed matched, and the raw flags behind any
// station that is not ok.
// Uses the client token only (no account). Prints counts and flag names,
// never a token.
// Run: fvm dart run tool/probe/cities.dart [contract ...]
// ignore_for_file: avoid_print
import 'dart:convert';

import 'package:biclou/data/api/client_token_store.dart';
import 'package:biclou/data/stations/station.dart';
import 'package:biclou/data/stations/stations_api.dart';
import 'package:biclou/domain/health.dart';
import 'package:biclou/domain/stations_view.dart';
import 'package:dio/dio.dart';

Future<void> main(List<String> args) async {
  final tokens = ClientTokenStore(dio: Dio(), load: () async => null, save: (_) async {});
  final token = await tokens.token();
  final dio = Dio(
    BaseOptions(
      baseUrl: 'https://api.cyclocity.fr',
      validateStatus: (_) => true,
      responseType: ResponseType.plain,
      headers: {'User-Agent': 'Biclou/1.0.4 (probe)'},
    ),
  );
  final auth = {'Authorization': 'Taknv1 $token'};

  Future<(int, Object?)> get(String path, {Map<String, String>? headers}) async {
    final r = await dio.get<String>(path, options: Options(headers: headers));
    Object? json;
    try {
      json = jsonDecode(r.data ?? '');
    } catch (_) {}
    return (r.statusCode ?? 0, json);
  }

  final (cStatus, cJson) = await get('/contracts', headers: auth);
  if (cJson is! List) {
    print('contracts: $cStatus');
    return;
  }
  final contracts = parseContracts(cJson);
  final wanted = args.isEmpty ? contracts : contracts.where((c) => args.contains(c.name)).toList();
  // Scalar contract fields whose value is not the same in every contract
  // (names and urls left out): a closed network may be flagged there.
  final values = <String, Set<String>>{};
  for (final raw in cJson.whereType<Map<Object?, Object?>>()) {
    for (final e in raw.entries) {
      if (e.value is Map || e.value is List) continue;
      (values['${e.key}'] ??= {}).add('${e.value}');
    }
  }
  final varying = [
    for (final e in values.entries)
      if (e.value.length > 1 && e.value.length < contracts.length) e.key,
  ];
  for (final raw in cJson.whereType<Map<Object?, Object?>>()) {
    if (!wanted.any((c) => c.name == raw['name'])) continue;
    print('${raw['name']}: ${[for (final k in varying) '$k=${raw[k]}'].join(' ')}');
  }
  for (final c in wanted) {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final (sStatus, sJson) = await get(
      '/contracts/${c.name}/stations',
      headers: {...auth, 'Accept': 'application/vnd.station.v4+json'},
    );
    final (lStatus, lJson) = await get('/contracts/${c.name}/gbfs/v3/station_status.json');
    final (iStatus, iJson) = await get('/contracts/${c.name}/gbfs/v3/station_information.json');
    final stations = parseStations(sJson is List ? sJson : const []);
    final live = lJson is Map ? LiveFeed.fromJson(lJson.cast<String, Object?>()) : null;
    final now = DateTime.now().toUtc();
    final view = mergeStations(
      network: Catalog(stations, now),
      live: live,
      terminals: parseCardTerminals(iJson),
    );
    final health = assessHealth(view, contractInMaintenance: c.inMaintenance);
    final byState = <StationState, int>{};
    for (final s in view.stations) {
      byState[s.state] = (byState[s.state] ?? 0) + 1;
    }
    final matched = stations.where((s) => live?.byNumber[s.number] != null).length;
    final liveAge = live == null ? '-' : '${now.difference(live.updatedAt).inSeconds}s';
    print(
      '${c.name.padRight(14)} maint=${c.inMaintenance ? 1 : 0} '
      'v4=$sStatus/${stations.length} gbfs=$lStatus/${live?.byNumber.length ?? '-'} '
      'age=$liveAge info=$iStatus matched=$matched '
      'health=${health.level.name} '
      'states=${byState.entries.map((e) => '${e.key.name}:${e.value}').join(',')} '
      'rentable=${view.stations.where((s) => s.canRent).length}',
    );
    // Raw flags of the stations that are not ok, summarised.
    final reasons = <String, int>{};
    for (final raw in sJson is List ? sJson : const []) {
      if (raw is! Map) continue;
      final s = Station.fromJson(raw.cast<String, Object?>());
      if (s == null || s.isTest) continue;
      final l = live?.byNumber[s.number];
      final key = [
        'v4 open=${raw['open']} active=${raw['active']} maint=${raw['maintenance']} '
            'conn=${raw['connected']} status=${raw['status']}',
        if (l != null)
          'gbfs inst=${l.installed} rent=${l.renting} ret=${l.returning} conn=${l.connected}',
        if (l == null) 'gbfs none',
      ].join(' | ');
      reasons[key] = (reasons[key] ?? 0) + 1;
    }
    final sorted = reasons.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    for (final e in sorted.take(4)) {
      print('    ${e.value.toString().padLeft(4)}  ${e.key}');
    }
  }
}
