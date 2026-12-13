// Checks the ticket a group rental buys for a friend (docs/api.md §6.7):
// the contract's `default.short.term.offer.id`, and whether Biclou can sell
// that offer in the app. Public data only; never prints a token.
// Run: fvm dart run tool/probe/friend_ticket_offer.dart [contract ...]
// ignore_for_file: avoid_print
import 'dart:convert';

import 'package:biclou/core/json.dart';
import 'package:biclou/data/account/models/offer.dart';
import 'package:biclou/data/api/client_token_store.dart';
import 'package:biclou/data/contract/contract.dart';
import 'package:biclou/domain/offers.dart';
import 'package:dio/dio.dart';

Future<void> main(List<String> args) async {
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
  for (final name in args.isEmpty ? ['toulouse'] : args) {
    final c = await dio.get<String>(
      '/contracts/$name',
      options: Options(headers: {'Accept': 'application/json'}),
    );
    if (c.statusCode != 200) {
      print('$name: contract ${c.statusCode}');
      continue;
    }
    final contract = Contract.fromJson(jsonDecode(c.data!) as Json);
    final id = contract.defaultShortTermOfferId;
    final r = await dio.get<String>(
      '/contracts/$name/offers',
      options: Options(headers: {'Accept': 'application/vnd.offer.v2+json'}),
    );
    print('$name: default.short.term.offer.id=$id, offers ${r.statusCode}');
    if (r.statusCode != 200 || id == null) continue;
    final offers = [
      for (final o in (jsonDecode(r.data!) as List).cast<Json>()) Offer.fromJson(o),
    ];
    final offer = offers.where((o) => o.id == id).firstOrNull;
    if (offer == null) {
      print('  offer $id absent from the public list (${offers.length} offers)');
      continue;
    }
    print(
      '  "${offer.title}" type=${offer.type.name} price=${offer.price} '
      'platforms=${offer.platforms.map((p) => p.name).toList()} '
      'badges=${offer.badges.length} isOnMobile=${offer.isOnMobile} '
      'sellsInApp=${sellsInApp(offer)}',
    );
  }
}
