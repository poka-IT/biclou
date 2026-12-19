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

  group('namePoint', () {
    final pressed = east(capitole, 1000);
    final point = Place(
      label: 'Point sur la carte',
      detail: 'près de Esquirol',
      position: pressed,
      kind: PlaceKind.point,
    );
    Place found(String label, LatLng at, {String detail = '31000 Toulouse'}) =>
        Place(label: label, detail: detail, position: at, kind: PlaceKind.address);

    test("takes the nearest answer's name, and keeps the pressed point", () {
      final named = namePoint(point, [
        found('6 Rue de Metz', north(pressed, 40)),
        found('4 Rue de Metz', north(pressed, 20)),
      ])!;
      expect(named.label, '4 Rue de Metz');
      expect(named.detail, '31000 Toulouse');
      expect(named.position, pressed);
      expect(named.kind, PlaceKind.point);
    });

    test('an answer about 100 m away, in a park or over the river, still names it', () {
      expect(
        namePoint(point, [found('Prairie des Filtres', north(pressed, 120))])?.label,
        'Prairie des Filtres',
      );
    });

    test('an answer too far would mislead: no name', () {
      expect(namePoint(point, [found('Chemin du Turel', north(pressed, 170))]), isNull);
      expect(pointNameRadius, lessThan(170));
    });

    test('no answer, no name', () {
      expect(namePoint(point, const []), isNull);
    });
  });

  group('favoriteStations', () {
    final stations = [
      station(10, at: east(capitole, 100)),
      station(20, at: east(capitole, 200)),
      station(30, at: east(capitole, 300)),
    ];

    test('resolves bookmarked numbers in the bookmark order', () {
      expect(favoriteStations(stations, const [30, 10]).map((s) => s.number), [30, 10]);
    });

    test('drops numbers absent from the city and duplicates', () {
      expect(favoriteStations(stations, const [99, 20, 20, 10]).map((s) => s.number), [20, 10]);
    });

    test('empty bookmarks return empty', () {
      expect(favoriteStations(stations, const []), isEmpty);
      expect(favoriteStations(const [], const [10]), isEmpty);
    });
  });

  group('recentsWithoutFavorites', () {
    const favStation = Place(
      label: 'Capitole',
      position: capitole,
      kind: PlaceKind.station,
      station: 10,
    );
    final otherStation = Place(
      label: 'Esquirol',
      position: east(capitole, 300),
      kind: PlaceKind.station,
      station: 20,
    );
    final poi = _at('Théâtre', capitole);

    test('drops recent stations that are already shown in favorites', () {
      expect(recentsWithoutFavorites([favStation, poi, otherStation], const {10}), [
        poi,
        otherStation,
      ]);
    });

    test('keeps everything when favorites are empty', () {
      expect(recentsWithoutFavorites([favStation, poi], const {}), [favStation, poi]);
    });
  });
}
