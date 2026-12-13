// Probes whether a Content-Type header on a GET changes the answer
// (docs/api.md §3.1). Prints statuses and content types only, never a token.
// Run: fvm dart run tool/probe/get_content_type.dart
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
      headers: {'Authorization': 'Taknv1 $token', 'User-Agent': 'Biclou/1.0.0 (probe)'},
    ),
  );
  const routes = <(String, String)>[
    ('/contracts/toulouse/bikes?stationNumber=1', 'application/vnd.bikes.v4+json'),
    ('/contracts/toulouse/rewards/configurations', 'application/vnd.rewards.v5+json'),
    ('/contracts/toulouse/stations/1', 'application/vnd.station.v4+json'),
    ('/contracts/toulouse', 'application/json'),
  ];
  const contentTypes = <String?>[null, 'application/json'];
  for (final (path, accept) in routes) {
    for (final type in contentTypes) {
      final r = await dio.get<String>(
        path,
        options: Options(headers: {'Accept': accept}, contentType: type),
      );
      print(
        '${r.statusCode} $path [Accept $accept] [Content-Type ${type ?? 'none'}]'
        ' -> ${r.headers.value('content-type')} ${r.data?.length ?? 0} chars',
      );
    }
  }
}
