import 'package:biclou/core/json.dart';
import 'package:biclou/data/stations/bike.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_http.dart';

List<Json> _raw() => asJsonList(readFixtureJson('stations/bikes_toulouse.json'));

Json _rawBike(int number) => _raw().firstWhere((b) => b['number'] == number);

Bike _bike(int number) => Bike.fromJson(_rawBike(number))!;

void main() {
  group('Bike.fromJson on the Toulouse capture', () {
    test('a mechanical bike: no battery, rating read', () {
      final b = _bike(20186);
      expect(b.id, '3a3aba9c-d7a9-4534-ad88-8cf3df490b8b');
      expect(b.type, BikeType.mechanical);
      expect(b.isElectric, isFalse);
      expect(b.stationNumber, 2);
      expect(b.standNumber, 1);
      expect(b.status, BikeStatus.available);
      expect(b.isReserved, isFalse);
      expect(b.isFree, isTrue);
      expect(b.batteryPercent, isNull);
      expect(b.batteryLevel, isNull);
      expect(b.battery, isNull, reason: 'bikeBatteryMv 0 is not a battery');
      expect(b.rating, 96.67);
      expect(b.ratingCount, 31);
      expect(b.lastRatingAt, DateTime.utc(2026, 12, 12, 9, 27, 12, 260, 372));
      expect(b.checked, isFalse);
      expect(b.lastSeen, isNull);
    });

    test('an electric bike: battery percent and level, last frame', () {
      final b = _bike(41262);
      expect(b.type, BikeType.electrical);
      expect(b.isElectric, isTrue);
      expect(b.batteryPercent, 50);
      expect(b.batteryLevel, 2);
      expect(b.battery, 50);
      expect(b.lastSeen, DateTime.utc(2026, 12, 12, 9, 28, 21));
    });

    test('a bike booked by someone is available but not free', () {
      final b = _bike(40318);
      expect(b.status, BikeStatus.available);
      expect(b.isReserved, isTrue);
      expect(b.isFree, isFalse);
    });

    test('a bike without votes has no rating and no stars', () {
      final b = _bike(20811);
      expect(b.rating, isNull);
      expect(b.ratingCount, 0);
      expect(b.lastRatingAt, isNull);
      expect(b.stars, isNull);
    });

    test('a checked bike', () {
      expect(_bike(42565).checked, isTrue);
    });

    test('no number is no bike', () {
      expect(Bike.fromJson(const {'id': 'x', 'type': 'MECHANICAL'}), isNull);
    });
  });

  group('stars', () {
    test('three from 85, two from 60, one below', () {
      expect(_bike(20186).stars, 3);
      expect(_bike(51810).stars, 2);
      Bike rated(double value) => Bike.fromJson({
        ..._rawBike(20186),
        'rating': {'value': value, 'count': 4},
      })!;
      expect(rated(85).stars, 3);
      expect(rated(84.99).stars, 2);
      expect(rated(60).stars, 2);
      expect(rated(59.9).stars, 1);
      expect(rated(30).stars, 1);
    });

    test('a value without votes gives no stars', () {
      final b = Bike.fromJson({
        ..._rawBike(20186),
        'rating': {'value': 100, 'count': 0},
      })!;
      expect(b.stars, isNull);
    });
  });

  group('battery', () {
    Bike withBattery(Map<String, Object?> battery) =>
        Bike.fromJson({..._rawBike(41262), 'battery': battery})!;

    test('falls back on the quarter level', () {
      expect(withBattery({'level': 3}).battery, 75);
    });

    test('ignores a percentage out of 0..100 (sensor noise, millivolts)', () {
      expect(withBattery({'percentage': 3650, 'level': 2}).batteryPercent, isNull);
      expect(withBattery({'percentage': 3650, 'level': 2}).battery, 50);
      expect(withBattery({'percentage': -1}).battery, isNull);
      expect(withBattery({'percentage': 0}).battery, 0);
      expect(withBattery({'percentage': 100}).battery, 100);
    });
  });

  group('score', () {
    test('a well rated bike with many votes beats one without votes', () {
      expect(_bike(20186).score, closeTo(96.67, 1e-9));
      expect(_bike(20811).score, 35);
      expect(_bike(20186).score, greaterThan(_bike(20811).score));
    });

    test('checked adds 15, an electric bike adds 0.4 point per battery percent', () {
      // 42565: no votes (70 * 0.5), checked (+15), 91 % (+36.4).
      expect(_bike(42565).score, closeTo(35 + 15 + 36.4, 1e-9));
    });

    test('an electric bike under 20 % falls far behind', () {
      final low = Bike.fromJson({
        ..._rawBike(41262),
        'battery': {'percentage': 15, 'level': 1},
      })!;
      final ok = _bike(41262);
      expect(low.score, lessThan(ok.score - 60));
    });

    test('an electric bike of unknown battery counts 50 %', () {
      final unknown = Bike.fromJson({..._rawBike(41262)}..remove('battery'))!;
      expect(unknown.battery, isNull);
      expect(unknown.score, closeTo(_bike(41262).score, 1e-9));
    });
  });

  group('enums', () {
    test('BikeType from the API name or the trip code', () {
      expect(BikeType.fromApi('MECHANICAL'), BikeType.mechanical);
      expect(BikeType.fromApi('electrical'), BikeType.electrical);
      expect(BikeType.fromApi('CARGO'), BikeType.unknown);
      expect(BikeType.fromApi(null), BikeType.unknown);
      expect(BikeType.fromCode(0), BikeType.mechanical);
      expect(BikeType.fromCode(1), BikeType.electrical);
      expect(BikeType.fromCode(7), BikeType.unknown);
    });

    test('BikeStatus groups the catalogue of statuses', () {
      expect(BikeStatus.fromApi('AVAILABLE'), BikeStatus.available);
      expect(BikeStatus.fromApi('available'), BikeStatus.available);
      expect(BikeStatus.fromApi('RENTED'), BikeStatus.rented);
      expect(BikeStatus.fromApi('RESERVED'), BikeStatus.reserved);
      expect(BikeStatus.fromApi('BOOKED'), BikeStatus.reserved);
      expect(BikeStatus.fromApi('MAINTENANCE'), BikeStatus.maintenance);
      expect(BikeStatus.fromApi('MAINTENANCE_HEAVY'), BikeStatus.maintenance);
      expect(BikeStatus.fromApi('TO_BE_REPARED'), BikeStatus.maintenance);
      expect(BikeStatus.fromApi('REGULATION'), BikeStatus.unknown);
      expect(BikeStatus.fromApi(null), BikeStatus.unknown);
    });
  });
}
