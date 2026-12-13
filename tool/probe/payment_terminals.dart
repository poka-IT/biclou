// Compares the two public sources of station payment terminals for a contract:
// `paymentTerminal` in `/stations` v4 and `rental_methods` in the GBFS
// station_information (docs/api.md §9.3). Prints counts and station numbers,
// never a token.
// Run: fvm dart run tool/probe/payment_terminals.dart [contract ...]
import 'dart:convert';
import 'dart:io';

import 'package:biclou/data/api/client_token_store.dart';
import 'package:biclou/data/api/media_types.dart';
import 'package:dio/dio.dart';

Future<void> main(List<String> args) async {
  final contracts = args.isEmpty ? ['toulouse'] : args;
  final tokens = ClientTokenStore(dio: Dio(), load: () async => null, save: (_) async {});
  final token = await tokens.token();
  final dio = Dio(
    BaseOptions(
      baseUrl: 'https://api.cyclocity.fr',
      validateStatus: (_) => true,
      responseType: ResponseType.plain,
      headers: {'User-Agent': 'Biclou/1.0.0 (probe)'},
    ),
  );
  for (final c in contracts) {
    stdout.writeln('== $c');
    final v4 = await dio.get<String>(
      '/contracts/$c/stations',
      options: Options(headers: {'Authorization': 'Taknv1 $token', 'Accept': MediaType.station}),
    );
    final stations = (jsonDecode(v4.data ?? '[]') as List).cast<Map<String, Object?>>();
    final values = <String, int>{};
    final withTerminal = <int>[];
    for (final s in stations) {
      final v = s['paymentTerminal'];
      values['$v'] = (values['$v'] ?? 0) + 1;
      if (v == true) withTerminal.add(s['number']! as int);
    }
    stdout.writeln(
      'v4 /stations: ${v4.statusCode}, ${stations.length} stations, paymentTerminal values $values',
    );
    stdout.writeln('  true: ${withTerminal..sort()}');

    for (final path in ['gbfs/v3/station_information.json', 'gbfs/v2/station_information.json']) {
      final r = await dio.get<String>('/contracts/$c/$path');
      if (r.statusCode != 200) {
        stdout.writeln('$path: ${r.statusCode}');
        continue;
      }
      final data = (jsonDecode(r.data!) as Map<String, Object?>)['data']! as Map<String, Object?>;
      final list = (data['stations']! as List).cast<Map<String, Object?>>();
      final methods = <String, List<String>>{};
      for (final s in list) {
        final m = (s['rental_methods'] as List?)?.join(',') ?? '(absent)';
        (methods[m] ??= []).add('${s['station_id']}');
      }
      stdout.writeln('$path: ${list.length} stations');
      methods.forEach((m, ids) {
        final sample = ids.take(80).join(' ');
        stdout.writeln(
          '  rental_methods [$m]: ${ids.length}${ids.length <= 80 ? ': $sample' : ''}',
        );
      });
      final card = {...?methods['creditcard']};
      final onlyV4 = withTerminal.where((n) => !card.contains('$n')).toList();
      stdout.writeln('  v4 true without creditcard: $onlyV4');
    }
  }
}
