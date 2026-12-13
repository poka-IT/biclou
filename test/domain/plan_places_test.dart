import 'package:biclou/data/geo/place.dart';
import 'package:biclou/domain/plan_places.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

import '../support/builders.dart';

Place _at(String label, LatLng p) => Place(label: label, position: p, kind: PlaceKind.poi);

void main() {
  group('nearestFirst', () {
    final places = [
      _at('far', east(capitole, 3000)),
      _at('near', east(capitole, 200)),
      _at('middle', east(capitole, 1000)),
      _at('also near', north(capitole, 200)),
    ];

    test('orders the places by distance from the user', () {
      expect(nearestFirst(places, capitole).map((p) => p.label), [
        'near',
        'also near',
        'middle',
        'far',
      ]);
    });

    test("keeps the geocoder's order without a position", () {
      expect(nearestFirst(places, null).map((p) => p.label), [
        'far',
        'near',
        'middle',
        'also near',
      ]);
    });

    test('leaves the input untouched', () {
      nearestFirst(places, capitole);
      expect(places.first.label, 'far');
    });
  });

  group('stationNear', () {
    final stations = [
      station(1, at: east(capitole, 450)),
      station(2, at: east(capitole, 120), open: false),
      station(3, at: north(capitole, 300)),
    ];

    test('names the nearest station, whatever its state', () {
      expect(stationNear(stations, capitole), 'Station 2');
    });

    test('nothing within about 500 m names nothing', () {
      expect(stationNear(stations, east(capitole, -2000)), isNull);
      expect(stationNear(const [], capitole), isNull);
    });

    test('the limit can be set', () {
      expect(stationNear(stations, capitole, maxMetres: 100), isNull);
    });
  });
}
