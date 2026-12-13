import 'package:biclou/data/api/media_types.dart';
import 'package:biclou/data/stations/bike.dart';
import 'package:biclou/data/stations/station.dart';
import 'package:biclou/data/stations/stations_api.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_http.dart';

FakeResponse _fixture(String name, String contentType) =>
    FakeResponse(200, readFixture('stations/$name'), contentType: contentType);

void main() {
  group('StationsApi.bikes', () {
    test('reads GET /contracts/{c}/bikes?stationNumber={n} in bikes v4', () async {
      final adapter = FakeAdapter(
        routes({
          'GET /contracts/toulouse/bikes': (_) =>
              _fixture('bikes_toulouse.json', 'application/vnd.bikes.v4+json;charset=UTF-8'),
        }),
      );
      final bikes = await StationsApi(fakeClient(adapter)).bikes('toulouse', 2);

      final r = adapter.last;
      expect(r.path, '/contracts/toulouse/bikes');
      expect(r.query, {
        'stationNumber': ['2'],
      });
      expect(r.header('accept'), MediaType.bikes);
      expect(r.header('authorization'), 'Taknv1 client-token');

      expect(bikes.map((b) => b.number), [20186, 20811, 40318, 41262, 42565, 51810]);
      final reserved = bikes.firstWhere((b) => b.number == 40318);
      expect(reserved.isReserved, isTrue);
      expect(reserved.isFree, isFalse);
      expect(reserved.id, 'b51dd1e3-28ce-4f37-8d57-466275f421f3');
    });

    test('an empty station answers an empty list', () async {
      final adapter = FakeAdapter(
        routes({'GET /contracts/toulouse/bikes': (_) => FakeResponse.json(const <Object?>[])}),
      );
      expect(await StationsApi(fakeClient(adapter)).bikes('toulouse', 55), isEmpty);
    });
  });

  group('StationsApi reads', () {
    test('stations catalogue in station v4, raw for the disk cache', () async {
      final adapter = FakeAdapter(
        routes({
          'GET /contracts/toulouse/stations': (_) =>
              _fixture('stations_toulouse.json', 'application/vnd.station.v4+json'),
        }),
      );
      final raw = await StationsApi(fakeClient(adapter)).stationsRaw('toulouse');
      expect(adapter.last.header('accept'), MediaType.station);
      expect(raw, hasLength(8));
      expect(parseStations(raw), hasLength(7));
    });

    test('GBFS live status is read without any token', () async {
      final adapter = FakeAdapter(
        routes({
          'GET /contracts/toulouse/gbfs/v3/station_status.json': (_) =>
              _fixture('gbfs_status_toulouse.json', 'application/json'),
        }),
      );
      final feed = await StationsApi(fakeClient(adapter)).live('toulouse');
      expect(adapter.last.header('authorization'), isNull);
      expect(feed.byNumber.keys, [1, 9008, 141, 303, 409, 1031]);
      expect(feed.updatedAt, DateTime.utc(2026, 12, 12, 8, 29, 52, 630));
    });

    test('card terminals come from the GBFS station information, without any token', () async {
      final adapter = FakeAdapter(
        routes({
          'GET /contracts/toulouse/gbfs/v3/station_information.json': (_) =>
              _fixture('gbfs_information_toulouse.json', 'application/json'),
        }),
      );
      final terminals = await StationsApi(fakeClient(adapter)).cardTerminals('toulouse');
      expect(adapter.last.header('authorization'), isNull);
      expect(terminals, {2, 131, 292});
    });

    test('one station, fresh', () async {
      final adapter = FakeAdapter(
        routes({
          'GET /contracts/toulouse/stations/409': (_) => FakeResponse.json(
            (readFixtureJson('stations/stations_toulouse.json')! as List).firstWhere(
              (s) => (s as Map)['number'] == 409,
            ),
          ),
        }),
      );
      final s = await StationsApi(fakeClient(adapter)).station('toulouse', 409);
      expect(adapter.last.header('accept'), MediaType.station);
      expect(s!.number, 409);
      expect(s.state, StationState.offline);
    });

    test('contracts list', () async {
      final adapter = FakeAdapter(
        routes({
          'GET /contracts': (_) => FakeResponse(200, readFixture('contract/contracts.json')),
        }),
      );
      final raw = await StationsApi(fakeClient(adapter)).contractsRaw();
      expect(parseContracts(raw).map((c) => c.name), [
        'lyon',
        'mulhouse',
        'jcdecauxbike',
        'toulouse',
        'toyama',
      ]);
    });
  });

  group('parseList', () {
    test('skips items that are not maps, that parse to null or that throw', () {
      final out = parseList<int>(
        [
          {'n': 1},
          'not a map',
          {'n': null},
          {'n': 'boom'},
          {'n': 4},
        ],
        (j) {
          final n = j['n'];
          if (n == 'boom') throw const FormatException('bad item');
          return n as int?;
        },
        'item',
      );
      expect(out, [1, 4]);
    });

    test('answers an empty list for a non-list', () {
      expect(parseList<int>({'n': 1}, (_) => 1, 'item'), isEmpty);
      expect(parseList<int>(null, (_) => 1, 'item'), isEmpty);
    });
  });

  group('parseContracts', () {
    test('drops contracts without a name', () {
      final out = parseContracts([
        {'id': 1, 'name': 'lyon'},
        {'id': 2, 'name': ''},
        {'id': 3},
      ]);
      expect(out.map((c) => c.name), ['lyon']);
    });
  });

  test('Bike list parse keeps the order of the payload', () {
    final raw = readFixtureJson('stations/bikes_toulouse.json');
    expect(parseList(raw, Bike.fromJson, 'bike').map((b) => b.standNumber), [1, 15, 8, 21, 14, 16]);
  });
}
