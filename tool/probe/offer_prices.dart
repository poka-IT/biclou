// Probes the unit of offer prices per currency (docs/api.md §3.4): prints,
// for a few contracts, the currency of the contract and the raw `price` of
// its public offers, never a token.
// Run: fvm dart run tool/probe/offer_prices.dart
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
  for (final contract in ['toyama', 'toulouse', 'lillestrom', 'brisbane']) {
    final c = await dio.get<String>(
      '/contracts/$contract',
      options: Options(headers: {'Accept': 'application/json'}),
    );
    final currency = c.statusCode == 200 ? (jsonDecode(c.data!) as Map)['currency'] : null;
    final r = await dio.get<String>(
      '/contracts/$contract/offers',
      options: Options(headers: {'Accept': 'application/vnd.offer.v2+json'}),
    );
    print('$contract: contract ${c.statusCode}, currency $currency, offers ${r.statusCode}');
    if (r.statusCode != 200) continue;
    final offers = (jsonDecode(r.data!) as List).cast<Map<String, Object?>>();
    for (final o in offers.take(8)) {
      final title = o['title'] ?? o['name'] ?? o['code'];
      print('  ${o['id']} price=${o['price']} platforms=${o['platforms']} "$title"');
    }
  }
}
