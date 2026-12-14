import 'dart:io';
import 'dart:typed_data';

import 'package:biclou/core/error/failure.dart';
import 'package:biclou/data/geo/geocoder.dart';
import 'package:biclou/data/geo/place.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

import '../../support/fake_http.dart';

const _toulouse = LatLng(43.6045, 1.444);

void main() {
  late FakeAdapter adapter;
  late Responder respond;
  late Geocoder geocoder;

  setUp(() {
    respond = (_) => FakeResponse(200, readFixture('geo/search_capitole.json'));
    adapter = FakeAdapter((r) => respond(r));
    geocoder = Geocoder(userAgent: 'Biclou/1.2.3', dio: Dio()..httpClientAdapter = adapter);
  });

  group('search request', () {
    test('asks Photon in French, biased to and boxed around the city centre', () async {
      await geocoder.search(' capitole ', centre: _toulouse);
      final r = adapter.last;
      expect(r.options.uri.host, 'photon.komoot.io');
      expect(r.path, '/api');
      expect(r.query['q'], ['capitole']);
      expect(r.query['lang'], ['fr']);
      expect(r.query['limit'], ['8']);
      // The contract's public centre: the user's position never leaves the
      // phone.
      expect(r.query['lat'], ['43.6045']);
      expect(r.query['lon'], ['1.444']);
      final box = r.query['bbox']!.single.split(',').map(double.parse).toList();
      expect(box, hasLength(4));
      // min lon, min lat, max lon, max lat, about 30 km each way.
      expect(box[0], closeTo(1.073, 0.01));
      expect(box[1], closeTo(43.334, 0.01));
      expect(box[2], closeTo(1.815, 0.01));
      expect(box[3], closeTo(43.874, 0.01));
    });

    test('sends the app name as User-Agent and nothing else about the user', () async {
      await geocoder.search('capitole', centre: _toulouse);
      final r = adapter.last;
      expect(r.header('user-agent'), 'Biclou/1.2.3');
      expect(r.header('authorization'), isNull);
      expect(r.header('identity'), isNull);
      expect(r.header('cookie'), isNull);
    });

    test('a blank query asks nothing', () async {
      expect(await geocoder.search('  ', centre: _toulouse), isEmpty);
      expect(adapter.requests, isEmpty);
    });

    test('on the adapter it is given, with its own timeouts', () async {
      final given = FakeAdapter((r) => respond(r));
      await Geocoder(userAgent: 'Biclou/1.2.3', adapter: given).search('x', centre: _toulouse);
      expect(given.last.options.connectTimeout, Geocoder.timeout);
      expect(given.last.options.receiveTimeout, Geocoder.timeout);
    });
  });

  group('places', () {
    test('points of interest, transit stops and areas get readable labels', () async {
      final places = await geocoder.search('capitole', centre: _toulouse);
      expect(places.map((p) => p.label), [
        'Capitole',
        'Capitole',
        'Capitole',
        'Théâtre du Capitole',
        'Place du Capitole',
      ]);
      expect(places.map((p) => p.kind), [
        PlaceKind.poi,
        PlaceKind.transit,
        PlaceKind.area,
        PlaceKind.poi,
        PlaceKind.area,
      ]);
      expect(places[0].detail, 'Rue Ernest Roschach, Toulouse');
      expect(places[1].detail, "Rue du Poids de l'Huile, Toulouse");
      expect(places[2].detail, '31000 Toulouse');
      expect(places[4].detail, 'Toulouse');
      // GeoJSON is [longitude, latitude].
      expect(places[0].position, const LatLng(43.6044439, 1.4444953));
    });

    test('an address reads as number and street, then postcode and city', () async {
      respond = (_) => FakeResponse(200, readFixture('geo/search_address.json'));
      final places = await geocoder.search("12 rue d'alsace", centre: _toulouse);
      expect(places, hasLength(1));
      expect(places.single.label, "12 Rue d'Alsace-Lorraine");
      expect(places.single.detail, '31000 Toulouse');
      expect(places.single.kind, PlaceKind.address);
    });

    test('segments of one street are shown once', () async {
      respond = (_) => FakeResponse(200, readFixture('geo/search_street.json'));
      final places = await geocoder.search('rue de metz', centre: _toulouse);
      expect(
        [for (final p in places) '${p.label} | ${p.detail}'],
        ['Rue de Metz | 31000 Toulouse', 'Rue de Metz | 31120 Portet-sur-Garonne'],
      );
      expect(places.first.kind, PlaceKind.street);
    });

    test('towns are kept, administrative boundaries dropped', () async {
      respond = (_) => FakeResponse(200, readFixture('geo/search_city.json'));
      final places = await geocoder.search('blagnac', centre: _toulouse);
      expect(
        [for (final p in places) '${p.kind.name} | ${p.label} | ${p.detail}'],
        [
          'city | Blagnac | Haute-Garonne',
          'transit | Blagnac | Avenue Pierre-Georges Latécoère, Blagnac',
        ],
      );
    });

    test('features without a point or a name are skipped', () async {
      respond = (_) => FakeResponse.json({
        'type': 'FeatureCollection',
        'features': [
          {
            'type': 'Feature',
            'properties': {'name': 'Nowhere'},
          },
          {
            'type': 'Feature',
            'properties': {'osm_key': 'highway'},
            'geometry': {
              'type': 'Point',
              'coordinates': [1.44, 43.6],
            },
          },
          'junk',
        ],
      });
      expect(await geocoder.search('x', centre: _toulouse), isEmpty);
    });
  });

  group('reverse', () {
    const daurade = LatLng(43.6000123, 1.4400049);

    setUp(() => respond = (_) => FakeResponse(200, readFixture('geo/reverse_daurade.json')));

    test('asks Photon in French for the few places at the pressed point', () async {
      await geocoder.reverse(daurade);
      final r = adapter.last;
      expect(r.options.uri.host, 'photon.komoot.io');
      expect(r.path, '/reverse');
      // About a metre: the label of a house, no finer.
      expect(r.query['lat'], ['43.60001']);
      expect(r.query['lon'], ['1.44']);
      expect(r.query['lang'], ['fr']);
      expect(r.query['limit'], ['3']);
      expect(r.query.containsKey('q'), isFalse);
      expect(r.header('user-agent'), 'Biclou/1.2.3');
      expect(r.header('authorization'), isNull);
    });

    test('reads the answer as places, nearest first', () async {
      final places = await geocoder.reverse(daurade);
      expect(
        [for (final p in places) '${p.kind.name} | ${p.label} | ${p.detail}'],
        [
          'address | 4 Quai de la Daurade | 31000 Toulouse',
          'poi | Le Café Cerise | 4 Quai de la Daurade, Toulouse',
          'address | 2 Rue du Tabac | 31000 Toulouse',
        ],
      );
    });

    test('a failure says it was the reverse lookup', () async {
      respond = (_) => const FakeResponse(502, 'Bad gateway', contentType: 'text/plain');
      try {
        await geocoder.reverse(daurade);
        fail('no failure');
      } on AppFailure catch (f) {
        expect(f.kind, FailureKind.serviceDown);
        expect(f.operation, 'reverse-geocode');
      }
    });
  });

  group('failures', () {
    Future<AppFailure> failure() async {
      try {
        await geocoder.search('capitole', centre: _toulouse);
      } on AppFailure catch (f) {
        return f;
      }
      fail('no failure');
    }

    test('no network is offline', () async {
      geocoder = Geocoder(
        userAgent: 'Biclou/1.2.3',
        dio: Dio()
          ..httpClientAdapter = _ThrowingAdapter(const SocketException('Failed host lookup')),
      );
      final f = await failure();
      expect(f.kind, FailureKind.offline);
      expect(f.operation, 'geocode');
    });

    test('a server error is the service being down', () async {
      respond = (_) => const FakeResponse(502, 'Bad gateway', contentType: 'text/plain');
      final f = await failure();
      expect(f.kind, FailureKind.serviceDown);
      expect(f.status, 502);
    });

    test('429 is a rate limit', () async {
      respond = (_) => const FakeResponse(429, '');
      expect((await failure()).kind, FailureKind.rateLimited);
    });

    test('an HTML page instead of JSON is a captive portal', () async {
      respond = (_) => FakeResponse.html('<html><body>Wi-Fi login</body></html>');
      expect((await failure()).kind, FailureKind.captivePortal);
    });

    test('unreadable JSON is a bad response', () async {
      respond = (_) => const FakeResponse(200, '{"type": "FeatureCol');
      expect((await failure()).kind, FailureKind.badResponse);
    });

    test('a cancelled search is cancelled', () async {
      final cancel = CancelToken()..cancel();
      try {
        await geocoder.search('capitole', centre: _toulouse, cancel: cancel);
        fail('no failure');
      } on AppFailure catch (f) {
        expect(f.kind, FailureKind.cancelled);
      }
    });
  });
}

/// Fails every request at the socket, as a phone without network does.
final class _ThrowingAdapter implements HttpClientAdapter {
  _ThrowingAdapter(this.error);

  final Object error;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => throw DioException.connectionError(
    requestOptions: options,
    reason: 'Failed host lookup',
    error: error,
  );

  @override
  void close({bool force = false}) {}
}
