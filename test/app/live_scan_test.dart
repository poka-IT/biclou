import 'package:biclou/app/live_scan.dart';
import 'package:biclou/data/account/account_api.dart';
import 'package:biclou/data/account/contract_content_api.dart';
import 'package:biclou/data/api/api_client.dart';
import 'package:biclou/data/api/client_token_store.dart';
import 'package:biclou/data/stations/stations_api.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_http.dart';

final class _Identity implements IdentitySource {
  @override
  Future<String> accessToken(String contract, {bool forceRefresh = false}) async => 'identity';
}

const _acc = '/contracts/toulouse/accounts/acc-1';

Map<String, Object?> _station(int n) => {
  'number': n,
  'name': '$n - STATION',
  'location': {'latitude': 43.6, 'longitude': 1.44},
};

/// The fixtures for the reads the scan needs to go on; `[]` for the rest.
FakeResponse _answer(Recorded r) {
  final line = '${r.method} ${r.path}';
  if (line == 'GET $_acc') return FakeResponse.json(readFixtureJson('account/account.json'));
  if (line == 'GET $_acc/rewards') {
    return FakeResponse.json(readFixtureJson('account/rewards.json'));
  }
  if (line == 'GET /contracts/toulouse/stations') {
    // 2002 is a favourite of the fixture account, 128 is not.
    return FakeResponse.json([_station(2002), _station(128)]);
  }
  if (line == 'GET $_acc/subscriptions') {
    return FakeResponse.json(readFixtureJson('account/subscriptions.json'));
  }
  if (line == 'GET /contracts/toulouse/offers') {
    return FakeResponse.json(readFixtureJson('account/offers.json'));
  }
  if (r.method == 'PATCH' && r.path == _acc) {
    return FakeResponse.json(readFixtureJson('account/account.json'));
  }
  if (r.method == 'PATCH') return FakeResponse.json(readFixtureJson('account/rewards.json'));
  if (r.method == 'DELETE') return const FakeResponse(204, '');
  return FakeResponse.json([]);
}

void main() {
  late FakeAdapter api;
  late ApiClient client;
  late LiveScan scan;

  setUp(() {
    api = FakeAdapter(_answer);
    client = ApiClient(
      userAgent: 'test',
      clientTokens: ClientTokenStore(
        dio: Dio()..httpClientAdapter = FakeAdapter((_) => FakeResponse.json({'accessToken': 'c'})),
        load: () async => null,
        save: (_) async {},
      ),
      identity: _Identity(),
      dio: Dio()..httpClientAdapter = api,
    );
    scan = LiveScan(
      client: client,
      stations: StationsApi(client),
      content: ContractContentApi(client, contract: 'toulouse'),
      account: AccountApi(client, contract: 'toulouse', accountId: 'acc-1'),
    );
  });

  test('sends no route that cannot be undone, and restores the client', () async {
    void observer(Exchange _) {}
    client.observer = observer;
    final report = await scan.run(appVersion: '1.0.0+1');

    final writes = [
      for (final r in api.requests)
        if (r.method != 'GET') '${r.method} ${r.path.replaceFirst(_acc, '')}',
    ];
    expect(writes, everyElement(isNot(contains('/trips'))));
    expect(writes, everyElement(isNot(anyOf(contains('/bookings'), contains('/processes')))));
    expect(writes, everyElement(isNot(anyOf(contains('/promocode'), contains('/checkout')))));
    expect(writes, everyElement(isNot(anyOf(contains('/mail'), contains('/rate')))));

    final routes = report['routes']! as Map<String, Object?>;
    expect(routes.keys, [for (final r in Routes.all) r.name]);
    for (final r in Routes.all.where((r) => r.scan == Scan.never)) {
      expect((routes[r.name]! as Map)['skipped'], 'not sent by the scan', reason: r.name);
    }
    expect(client.refuseIrreversible, isFalse);
    expect(client.observer, same(observer));
  });

  test('adds a station outside the favourites, then removes it', () async {
    await scan.run(appVersion: '1.0.0+1');
    final bookmarks = [
      for (final r in api.requests)
        if (r.path.contains('/stationbookmarks/')) '${r.method} ${r.path.split('/').last}',
    ];
    expect(bookmarks, ['POST 128', 'DELETE 128']);
  });

  test('sets the rewards and profile values to what they already are', () async {
    await scan.run(appVersion: '1.0.0+1');
    final patches = {
      for (final r in api.requests)
        if (r.method == 'PATCH') r.path.replaceFirst(_acc, ''): r.json,
    };
    expect(patches, {
      '/rewards': {'autoSpend': true},
      '': {'country': 'FR'},
    });
  });

  test('a scan that meets only refusals still reports every route', () async {
    final down = FakeAdapter((_) => FakeResponse.error(400, 'refused'));
    final c = ApiClient(
      userAgent: 'test',
      clientTokens: ClientTokenStore(
        dio: Dio()..httpClientAdapter = FakeAdapter((_) => FakeResponse.json({'accessToken': 'c'})),
        load: () async => null,
        save: (_) async {},
      ),
      identity: _Identity(),
      dio: Dio()..httpClientAdapter = down,
    );
    final report = await LiveScan(
      client: c,
      stations: StationsApi(c),
      content: ContractContentApi(c, contract: 'toulouse'),
      account: AccountApi(c, contract: 'toulouse', accountId: 'acc-1'),
    ).run(appVersion: '1.0.0+1');
    final routes = (report['routes']! as Map<String, Object?>).cast<String, Map<String, Object?>>();
    expect(routes['stations']!['status'], 400);
    expect(routes['stations']!['ok'], isFalse);
    expect(routes['bookmark.add']!['skipped'], 'profile unread');
    expect(down.requests.where((r) => r.method == 'POST' && r.path.contains('/trips')), isEmpty);
  });

  test('a scan result is ok on a 2xx or a coded 404 only', () {
    ScanResult result(int? status, {String? code, bool html = false}) => ScanResult(
      Routes.stats,
      exchange: Exchange(Routes.stats, status: status, errorCode: code, html: html),
    );
    expect(result(200).ok, isTrue);
    expect(result(404, code: 'stats.exception.stats.not.found').ok, isTrue);
    expect(result(404).ok, isFalse);
    expect(result(415).ok, isFalse);
    expect(result(500, code: 'x').ok, isFalse);
    expect(result(200, html: true).ok, isFalse);
    expect(result(null).ok, isFalse);
    expect(const ScanResult(Routes.stats, skipped: 'x').ok, isFalse);
  });
}
