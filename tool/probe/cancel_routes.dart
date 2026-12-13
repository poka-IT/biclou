// Probes whether the API has any route that cancels a bike release or a
// booking (docs/api.md §5.7, §5.10). Neither the Android app nor the
// Toulouse website declares one; this asks the server itself.
//
// Every request targets a made-up account (all-zero UUID) with the client
// token only, so nothing reaches a real account. The server tells three
// cases apart:
//   - a path and method it serves reach the account lookup and answer
//     404 accounts.exception.notfound.contract.account;
//   - a path it serves with another method answers 405 with an Allow header;
//   - a path it does not serve answers 404 without that code.
// OPTIONS returns the Allow header of a served path.
// Prints statuses, Allow headers, content types and error codes only,
// never a token.
// Run: fvm dart run tool/probe/cancel_routes.dart
// ignore_for_file: avoid_print
import 'dart:convert';

import 'package:biclou/data/api/client_token_store.dart';
import 'package:dio/dio.dart';

const _zero = '00000000-0000-0000-0000-000000000000';
const _account = '/contracts/toulouse/accounts/$_zero';

Future<void> main() async {
  final tokens = ClientTokenStore(dio: Dio(), load: () async => null, save: (_) async {});
  final token = await tokens.token();
  final dio = Dio(
    BaseOptions(
      baseUrl: 'https://api.cyclocity.fr',
      validateStatus: (_) => true,
      responseType: ResponseType.plain,
      headers: {'Authorization': 'Taknv1 $token', 'User-Agent': 'Biclou/1.0.3 (probe)'},
    ),
  );

  String describe(Response<String> r) {
    final body = r.data ?? '';
    String shown;
    try {
      final j = jsonDecode(body);
      shown = j is Map ? 'code=${j['code'] ?? j['error'] ?? j.keys.toList()}' : 'json';
    } catch (_) {
      final title = RegExp('<title>([^<]*)</title>').firstMatch(body)?.group(1);
      shown = title ?? (body.isEmpty ? 'empty' : '${body.length}B text');
    }
    final allow = r.headers.value('allow');
    return '${r.statusCode}${allow == null ? '' : ' Allow: $allow'} '
        '${r.headers.value('content-type') ?? '-'} $shown';
  }

  Future<void> send(String method, String path, {Object? body}) async {
    final r = await dio.request<String>(
      '$_account$path',
      data: body,
      options: Options(method: method, contentType: body == null ? null : 'application/json'),
    );
    print('$method {account}$path -> ${describe(r)}');
  }

  print('-- calibration: served paths and an unknown one');
  await send('OPTIONS', '/stationbookmarks/128');
  await send('PUT', '/stationbookmarks/128');
  await send('OPTIONS', '/trips/$_zero/rate');
  await send('OPTIONS', '/subscriptions/$_zero/trips');
  await send('OPTIONS', '/bookings');
  await send('GET', '/bookings');
  await send('OPTIONS', '/no-such-resource');
  await send('GET', '/no-such-resource');

  print('-- booking: any cancel?');
  await send('DELETE', '/bookings');
  await send('PATCH', '/bookings', body: <String, Object?>{});
  await send('PUT', '/bookings', body: <String, Object?>{});
  await send('OPTIONS', '/bookings/$_zero');
  await send('GET', '/bookings/$_zero');
  await send('DELETE', '/bookings/$_zero');
  await send('PATCH', '/bookings/$_zero', body: <String, Object?>{});
  await send('OPTIONS', '/bookings/$_zero/cancel');
  await send('POST', '/bookings/$_zero/cancel', body: <String, Object?>{});

  print('-- release: any cancel?');
  await send('DELETE', '/subscriptions/$_zero/trips');
  await send('PATCH', '/subscriptions/$_zero/trips', body: <String, Object?>{});
  await send('OPTIONS', '/subscriptions/$_zero/trips/$_zero');
  await send('DELETE', '/subscriptions/$_zero/trips/$_zero');
  await send('OPTIONS', '/trips/ongoing');
  await send('DELETE', '/trips/ongoing');
  await send('OPTIONS', '/trips');
  await send('OPTIONS', '/trips/$_zero');
  await send('DELETE', '/trips/$_zero');
  await send('PATCH', '/trips/$_zero', body: <String, Object?>{});
  await send('OPTIONS', '/trips/$_zero/cancel');
  await send('POST', '/trips/$_zero/cancel', body: <String, Object?>{});
}
