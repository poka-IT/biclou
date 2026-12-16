import 'package:biclou/data/contract/contract.dart';
import 'package:biclou/domain/map_filter.dart';
import 'package:biclou/domain/nearby.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

import '../support/builders.dart';

void main() {
  group('MapFilter', () {
    final s = station(1, mechanical: 2, electrical: 3, docks: 7, terminal: true);

    test('counts what the filter is about', () {
      expect(MapFilter.bikes.countFor(s), 5);
      expect(MapFilter.electric.countFor(s), 3);
      expect(MapFilter.docks.countFor(s), 7);
      expect(MapFilter.terminal.countFor(s), 5);
    });

    test('electric only: every bike the pin counts is electric', () {
      final electricOnly = station(5, electrical: 2);
      expect(MapFilter.bikes.electricOnly(electricOnly), isTrue);
      expect(MapFilter.terminal.electricOnly(electricOnly), isTrue);
      expect(MapFilter.electric.electricOnly(electricOnly), isTrue);
      expect(MapFilter.bikes.electricOnly(s), isFalse);
      expect(MapFilter.bikes.electricOnly(station(6, mechanical: 1)), isFalse);
      expect(MapFilter.bikes.electricOnly(station(7)), isFalse);
      expect(MapFilter.electric.electricOnly(station(8, mechanical: 3)), isFalse);
      expect(MapFilter.docks.electricOnly(electricOnly), isFalse);
    });

    test('the terminal filter shows only stations with a payment terminal', () {
      expect(MapFilter.terminal.shows(s), isTrue);
      expect(MapFilter.terminal.shows(station(2)), isFalse);
      expect(MapFilter.bikes.shows(station(2)), isTrue);
    });

    test('a station is usable when it can serve the filter now', () {
      expect(MapFilter.bikes.usable(s), isTrue);
      expect(MapFilter.electric.usable(station(3, mechanical: 4)), isFalse);
      expect(MapFilter.docks.usable(station(4, docks: 0)), isFalse);
      expect(
        MapFilter.bikes.usable(station(5, mechanical: 3, connected: false)),
        isFalse,
        reason: 'cannot release',
      );
      expect(
        MapFilter.docks.usable(station(6, docks: 3, connected: false)),
        isTrue,
        reason: 'docks still lock',
      );
      expect(MapFilter.bikes.usable(station(7, mechanical: 3, renting: false)), isFalse);
      expect(MapFilter.docks.usable(station(8, docks: 3, returning: false)), isFalse);
    });
  });

  group('nearestUsable', () {
    test('picks the closest usable station', () {
      final near = station(1, at: east(capitole, 100));
      final nearer = station(2, at: east(capitole, 50), mechanical: 1);
      final far = station(3, at: east(capitole, 400), mechanical: 4);
      final hit = nearestUsable([near, nearer, far], capitole, MapFilter.bikes);
      expect(hit!.station.number, 2);
      expect(hit.metres, closeTo(50, 1));
    });

    test('null when nothing is usable', () {
      expect(nearestUsable([station(1)], capitole, MapFilter.bikes), isNull);
    });

    test('null past a walk: from Toulouse, Dublin has no nearest station', () {
      final beyond = station(1, at: east(capitole, nearbyLimitMetres + 200), mechanical: 2);
      final within = station(2, at: east(capitole, nearbyLimitMetres - 200), mechanical: 2);
      expect(nearestUsable([beyond], capitole, MapFilter.bikes), isNull);
      expect(nearestUsable([beyond, within], capitole, MapFilter.bikes)?.station.number, 2);
    });
  });

  test('byDistance sorts by distance', () {
    final list = byDistance([
      station(1, at: east(capitole, 300)),
      station(2, at: east(capitole, 10)),
    ], capitole);
    expect(list.map((n) => n.station.number), [2, 1]);
  });

  group('nearestContract', () {
    Contract city(String name, LatLng center) => Contract.fromJson({
      'name': name,
      'geoPosition': {'latitude': '${center.latitude}', 'longitude': '${center.longitude}'},
    });

    final toulouse = city('toulouse', capitole);
    final lyon = city('lyon', const LatLng(45.764, 4.8357));

    test('the city around the user', () {
      expect(nearestContract([lyon, toulouse], east(capitole, 5000))?.name, 'toulouse');
    });

    test('none beyond 40 km', () {
      expect(nearestContract([lyon, toulouse], const LatLng(44.8378, -0.5792)), isNull);
    });
  });

  group('initial camera', () {
    test('the saved position when it is in the city', () {
      final saved = east(capitole, 2000);
      expect(initialCenter(saved: saved, cityCenter: capitole), saved);
    });

    test('the city centre when the saved position is elsewhere or missing', () {
      expect(initialCenter(saved: const LatLng(48.85, 2.35), cityCenter: capitole), capitole);
      expect(initialCenter(saved: null, cityCenter: capitole), capitole);
    });

    test('saved positions round-trip at about 100 m', () {
      final text = formatSavedPosition(const LatLng(43.604512, 1.444087));
      expect(text, '43.605,1.444');
      expect(parseSavedPosition(text), const LatLng(43.605, 1.444));
      expect(parseSavedPosition('garbage'), isNull);
      expect(parseSavedPosition(null), isNull);
    });
  });
}
