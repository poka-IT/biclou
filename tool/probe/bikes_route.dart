// Probes which route returns the bikes of a station (docs/api.md §5.3).
// Prints statuses and field names only, never a token.
// Run: fvm dart run tool/probe/bikes_route.dart
// ignore_for_file: avoid_print
import 'dart:convert';

import 'package:biclou/data/api/client_token_store.dart';
import 'package:dio/dio.dart';

Future<void> main() async {
  final tokens = ClientTokenStore(dio: Dio(), load: () async => null, save: (_) async {});
  final token = await tokens.token();
  final dio = Dio(
    BaseOptions(
      baseUrl: 'https://api.cyclocity.fr',
      validateStatus: (_) => true,
      responseType: ResponseType.plain,
      headers: {'Authorization': 'Taknv1 $token', 'User-Agent': 'Biclou/1.0.0 (probe)'},
    ),
  );
  const station = 1;
  final cases = <(String, String)>[
    ('/contracts/toulouse/stations/$station/bikes', 'application/vnd.bikes.v4+json'),
    ('/contracts/toulouse/stations/$station/bikes', 'application/json'),
    ('/contracts/toulouse/bikes?stationNumber=$station', 'application/vnd.bikes.v4+json'),
    ('/contracts/toulouse/bikes?stationNumber=$station', 'application/json'),
  ];
  for (final (path, accept) in cases) {
    final r = await dio.get<String>(path, options: Options(headers: {'Accept': accept}));
    final body = r.data ?? '';
    String shape;
    try {
      final j = jsonDecode(body);
      shape = j is List
          ? 'list(${j.length}) keys=${j.isEmpty ? [] : (j.first as Map).keys.toList()}'
          : 'object keys=${(j as Map).keys.toList()}';
    } catch (_) {
      shape = 'non-JSON ${body.length} chars';
    }
    print('${r.statusCode} $path [$accept] ${r.headers.value('content-type')} -> $shape');
  }
}
