// Saves the bikes of a few stations (public data) to compare with Bike.fromJson.
// Run: fvm dart run tool/probe/bikes_dump.dart <output dir>
import 'dart:convert';
import 'dart:io';

import 'package:biclou/data/api/client_token_store.dart';
import 'package:dio/dio.dart';

Future<void> main(List<String> args) async {
  final out = Directory(args.first)..createSync(recursive: true);
  final tokens = ClientTokenStore(dio: Dio(), load: () async => null, save: (_) async {});
  final token = await tokens.token();
  final dio = Dio(
    BaseOptions(
      baseUrl: 'https://api.cyclocity.fr',
      validateStatus: (_) => true,
      responseType: ResponseType.plain,
      headers: {
        'Authorization': 'Taknv1 $token',
        'User-Agent': 'Biclou/1.0.0 (probe)',
        'Accept': 'application/vnd.bikes.v4+json',
      },
    ),
  );
  final keys = <String, int>{};
  final samples = <String, Set<String>>{};
  for (final station in [1, 2, 3, 55, 100]) {
    final r = await dio.get<String>(
      '/contracts/toulouse/bikes',
      queryParameters: {'stationNumber': station},
    );
    File('${out.path}/bikes_station_$station.json').writeAsStringSync(r.data ?? '');
    final list = jsonDecode(r.data ?? '[]') as List;
    for (final b in list.cast<Map<String, Object?>>()) {
      for (final e in b.entries) {
        keys[e.key] = (keys[e.key] ?? 0) + 1;
        if (const {
          'type',
          'status',
          'statusLabel',
          'energySource',
          'hasBattery',
          'checked',
          'isReserved',
        }.contains(e.key)) {
          (samples[e.key] ??= {}).add('${e.value}');
        }
        if (e.key == 'battery' || e.key == 'bikeBatteryMv' || e.key == 'rating') {
          final s = samples[e.key] ??= {};
          if (s.length < 4) s.add(jsonEncode(e.value));
        }
      }
    }
    stdout.writeln('station $station: ${r.statusCode}, ${list.length} bikes');
  }
  stdout.writeln('keys: $keys');
  samples.forEach((k, v) => stdout.writeln('  $k: $v'));
}
