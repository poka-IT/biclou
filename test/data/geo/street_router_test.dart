import 'package:biclou/core/error/failure.dart';
import 'package:biclou/core/geo.dart';
import 'package:biclou/data/geo/street_router.dart';
import 'package:dio/dio.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

import '../../support/fake_http.dart';

// Two points of the fixtures: the Capitole courtyard and a spot near
// Jean-Jaurès, as sent when the fixtures were captured (2026-12-12).
const _capitole = LatLng(43.6045, 1.4442);
const _jeanJaures = LatLng(43.611, 1.4537);
const _pomme = LatLng(43.603, 1.446);

void main() {
  group('decodePolyline', () {
    // The example of Google's format description, at precision 5.
    const sample = '_p~iF~ps|U_ulLnnqC_mqNvxq`@';

    test('reads the reference example at precision 5', () {
      final points = decodePolyline(sample, precision: 5);
      expect(points, hasLength(3));
      expect(points[0].latitude, closeTo(38.5, 1e-9));
      expect(points[0].longitude, closeTo(-120.2, 1e-9));
      expect(points[1].latitude, closeTo(40.7, 1e-9));
      expect(points[1].longitude, closeTo(-120.95, 1e-9));
      expect(points[2].latitude, closeTo(43.252, 1e-9));
      expect(points[2].longitude, closeTo(-126.453, 1e-9));
    });

    test('precision 6 divides by a million', () {
      final points = decodePolyline(sample);
      expect(points[0].latitude, closeTo(3.85, 1e-9));
      expect(points[0].longitude, closeTo(-12.02, 1e-9));
    });

    test('an empty string is no point', () {
      expect(decodePolyline(''), isEmpty);
    });

    test('a truncated string throws a bad response', () {
      expect(
        () => decodePolyline('_p~iF~ps|U_'),
        throwsA(isA<AppFailure>().having((f) => f.kind, 'kind', FailureKind.badResponse)),
      );
    });
  });

  group('parseOsrmRoute', () {
    test('reads length, duration and the line of a bike route', () {
      final r = parseOsrmRoute(readFixtureJson('geo/route_bike.json'));
      expect(r.metres, closeTo(1377.1, 0.01));
      expect(r.duration, const Duration(milliseconds: 543500));
      expect(r.points.length, greaterThan(50));
      // The line starts where the engine met the street, 1 m from the
      // point asked, and ends near Jean-Jaurès.
      expect(metresBetween(r.points.first, const LatLng(43.604512, 1.444198)), lessThan(0.5));
      expect(metresBetween(r.points.last, _jeanJaures), lessThan(20));
    });

    test('a refusal of the engine is a bad response with its code', () {
      expect(
        () => parseOsrmRoute({'code': 'NoRoute', 'message': 'Impossible route'}),
        throwsA(
          isA<AppFailure>()
              .having((f) => f.kind, 'kind', FailureKind.badResponse)
              .having((f) => f.code, 'code', 'route.NoRoute'),
        ),
      );
    });

    test('an answer without a route is a bad response', () {
      expect(
        () => parseOsrmRoute({'code': 'Ok', 'routes': <Object?>[]}),
        throwsA(isA<AppFailure>().having((f) => f.kind, 'kind', FailureKind.badResponse)),
      );
      expect(() => parseOsrmRoute('junk'), throwsA(isA<AppFailure>()));
    });
  });

  group('joinEnds', () {
    test('the line reaches the points asked, so it meets the pins', () {
      final line = [const LatLng(43.6046, 1.4443), const LatLng(43.6100, 1.4530)];
      final joined = joinEnds(line, from: _capitole, to: _jeanJaures);
      expect(joined.first, _capitole);
      expect(joined.last, _jeanJaures);
      expect(joined.sublist(1, 3), line);
    });

    test('an end already on the point is not doubled', () {
      final line = [_capitole, _jeanJaures];
      expect(joinEnds(line, from: _capitole, to: _jeanJaures), line);
    });

    test('no line: the straight segment', () {
      expect(joinEnds(const [], from: _capitole, to: _jeanJaures), [_capitole, _jeanJaures]);
    });
  });

  group('StreetRouter', () {
    late FakeAdapter adapter;
    late Responder respond;
    late StreetRouter router;

    setUp(() {
      respond = routes({
        RegExp('GET /routed-bike/.*'): (_) => FakeResponse(200, readFixture('geo/route_bike.json')),
        RegExp('GET /routed-foot/.*'): (_) => FakeResponse(200, readFixture('geo/route_foot.json')),
      });
      adapter = FakeAdapter((r) => respond(r));
      router = StreetRouter(userAgent: 'Biclou/1.2.3', dio: Dio()..httpClientAdapter = adapter);
    });

    test('asks the bike profile of the FOSSGIS server, longitude first', () async {
      await router.route(_capitole, _jeanJaures, TravelMode.bike);
      final r = adapter.last;
      expect(r.options.uri.host, 'routing.openstreetmap.de');
      expect(r.path, '/routed-bike/route/v1/driving/1.444200,43.604500;1.453700,43.611000');
      expect(r.query['overview'], ['full']);
      expect(r.query['geometries'], ['polyline6']);
      expect(r.query['steps'], ['false']);
      expect(r.query['alternatives'], ['false']);
    });

    test('on the adapter it is given, with its own timeouts', () async {
      final given = FakeAdapter((r) => respond(r));
      await StreetRouter(
        userAgent: 'Biclou/1.2.3',
        adapter: given,
      ).route(_capitole, _jeanJaures, TravelMode.bike);
      expect(given.last.options.connectTimeout, StreetRouter.timeout);
      expect(given.last.options.receiveTimeout, StreetRouter.timeout);
    });

    test('a walk asks the foot profile', () async {
      final route = await router.route(_capitole, _pomme, TravelMode.foot);
      expect(adapter.last.path, startsWith('/routed-foot/route/v1/driving/'));
      expect(route.metres, closeTo(288.3, 0.01));
      expect(route.duration, const Duration(milliseconds: 230900));
    });

    test('sends the app name as User-Agent and nothing about the account', () async {
      await router.route(_capitole, _jeanJaures, TravelMode.bike);
      final r = adapter.last;
      expect(r.header('user-agent'), 'Biclou/1.2.3');
      expect(r.header('authorization'), isNull);
      expect(r.header('identity'), isNull);
      expect(r.header('cookie'), isNull);
    });

    test('the route is joined to the points asked', () async {
      final route = await router.route(_capitole, _jeanJaures, TravelMode.bike);
      expect(route.points.first, _capitole);
      expect(route.points.last, _jeanJaures);
    });

    test('a 400 of the engine fails with its code', () async {
      respond = (_) => FakeResponse.json({
        'code': 'InvalidValue',
        'message': 'Invalid coordinate value.',
      }, status: 400);
      await expectLater(
        router.route(_capitole, _jeanJaures, TravelMode.bike),
        throwsA(
          isA<AppFailure>()
              .having((f) => f.code, 'code', 'route.InvalidValue')
              .having((f) => f.status, 'status', 400)
              .having((f) => f.operation, 'operation', 'route'),
        ),
      );
    });

    test('a server failure is a service failure', () async {
      respond = (_) => const FakeResponse(503, 'busy');
      await expectLater(
        router.route(_capitole, _jeanJaures, TravelMode.bike),
        throwsA(isA<AppFailure>().having((f) => f.kind, 'kind', FailureKind.serviceDown)),
      );
    });

    test('a web page instead of JSON is a captive portal', () async {
      respond = (_) => FakeResponse.html('<html>Wi-Fi</html>');
      await expectLater(
        router.route(_capitole, _jeanJaures, TravelMode.bike),
        throwsA(isA<AppFailure>().having((f) => f.kind, 'kind', FailureKind.captivePortal)),
      );
    });

    test('at most one request a second, as the server asks', () {
      fakeAsync((async) {
        final done = <int>[];
        router.route(_capitole, _jeanJaures, TravelMode.bike).then((_) => done.add(1));
        router.route(_capitole, _pomme, TravelMode.foot).then((_) => done.add(2));
        async.elapse(const Duration(milliseconds: 500));
        expect(adapter.requests, hasLength(1));
        async.elapse(const Duration(milliseconds: 600));
        expect(adapter.requests, hasLength(2));
        async.flushMicrotasks();
        expect(done, [1, 2]);
      });
    });
  });
}
