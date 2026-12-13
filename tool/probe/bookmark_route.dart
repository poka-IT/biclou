// Probes how the API treats the shapes of a station bookmark request
// (docs/api.md §10.1 point 22): final slash, Content-Type, empty body.
// Without an account: public routes with and without a final slash, and
// the bookmark route of a made-up account with the client token only,
// which sends nothing to any real account.
// Prints statuses, content types and page titles only, never a token.
// Run: fvm dart run tool/probe/bookmark_route.dart
// ignore_for_file: avoid_print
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
      headers: {'Authorization': 'Taknv1 $token', 'User-Agent': 'Biclou/1.0.3 (probe)'},
    ),
  );

  String describe(Response<String> r) {
    final body = r.data ?? '';
    final title = RegExp('<title>([^<]*)</title>').firstMatch(body)?.group(1);
    final shown = title ?? (body.length > 120 ? '${body.substring(0, 120)}...' : body);
    return '${r.statusCode} ${r.headers.value('content-type')} ${body.length}B $shown';
  }

  print('-- public reads, with and without a final slash');
  for (final (path, accept) in [
    ('/contracts/toulouse/rewards/configurations', 'application/json'),
    ('/contracts/toulouse/rewards/configurations/', 'application/json'),
    ('/contracts/toulouse/events?page=0&size=1', 'application/json'),
    ('/contracts/toulouse/events/?page=0&size=1', 'application/json'),
  ]) {
    final r = await dio.get<String>(path, options: Options(headers: {'Accept': accept}));
    print('GET $path -> ${describe(r)}');
  }

  print('-- bookmark route of a made-up account, client token only');
  const base =
      '/contracts/toulouse/accounts/00000000-0000-0000-0000-000000000000/stationbookmarks/128';
  const v4 = 'application/vnd.account.v4+json';
  for (final (label, path, contentType, Object? body) in [
    ('Biclou 1.0.3: slash, json, no body', '$base/', 'application/json', null),
    ('web: no slash, v4, {}', base, v4, '{}'),
    ('Android: slash, no type, no body', '$base/', null, null),
    ('slash, v4, {}', '$base/', v4, '{}'),
    ('no slash, json, no body', base, 'application/json', null),
  ]) {
    final r = await dio.post<String>(
      path,
      data: body,
      options: Options(
        headers: {'Accept': v4, 'Content-Type': ?contentType},
        contentType: contentType,
      ),
    );
    print('POST [$label] -> ${describe(r)}');
  }
}
