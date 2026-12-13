import 'package:biclou/core/geo.dart';
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

void main() {
  group('metresBetween', () {
    test('is zero for the same point', () {
      const p = LatLng(43.604652, 1.444209);
      expect(metresBetween(p, p), 0);
    });

    test('one hundredth of a degree of latitude is about 1112 m', () {
      final d = metresBetween(const LatLng(43.60, 1.44), const LatLng(43.61, 1.44));
      expect(d, closeTo(1112, 3));
    });

    test('city centre to station 1: 51 m south and 102 m east make about 114 m', () {
      final d = metresBetween(const LatLng(43.604652, 1.444209), const LatLng(43.60419, 1.445475));
      expect(d, inInclusiveRange(110, 118));
    });

    test('is symmetric', () {
      const a = LatLng(43.597386, 1.349843);
      const b = LatLng(43.56876, 1.50353);
      expect(metresBetween(a, b), metresBetween(b, a));
    });
  });

  group('travel times', () {
    test('walking: straight line times the detour factor at 4.5 km/h', () {
      expect(walkingTime(1000), const Duration(seconds: 1040));
      expect(walkingTime(0), Duration.zero);
    });

    test('cycling: straight line times the detour factor at 15 km/h', () {
      expect(cyclingTime(4200), const Duration(seconds: 1300));
      expect(cyclingTime(1000), const Duration(seconds: 310));
    });
  });

  group('UserLocation.isFresh', () {
    final at = DateTime.utc(2026, 12, 12, 9);
    final fix = UserLocation(const LatLng(43.6, 1.44), accuracy: 12, at: at);

    test('fresh for less than two minutes', () {
      withClock(Clock.fixed(at), () => expect(fix.isFresh, isTrue));
      withClock(
        Clock.fixed(at.add(const Duration(minutes: 1, seconds: 59))),
        () => expect(fix.isFresh, isTrue),
      );
    });

    test('stale from two minutes on', () {
      withClock(
        Clock.fixed(at.add(const Duration(minutes: 2))),
        () => expect(fix.isFresh, isFalse),
      );
    });
  });
}
