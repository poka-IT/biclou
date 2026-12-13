import 'package:biclou/core/format.dart';
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

/// No-break space before the currency symbol, narrow no-break space between
/// groups of digits (CLDR, French).
const _nbsp = ' ';
const _nnbsp = ' ';

void main() {
  setUpAll(() => initializeDateFormatting('fr'));

  group('distance', () {
    test('metres are rounded to ten', () {
      expect(Fmt.distance(0), '0 m');
      expect(Fmt.distance(4), '0 m');
      expect(Fmt.distance(15), '20 m');
      expect(Fmt.distance(994), '990 m');
    });

    test('switches to kilometres with one decimal below 10 km', () {
      expect(Fmt.distance(1000), '1,0 km');
      expect(Fmt.distance(1540), '1,5 km');
      expect(Fmt.distance(9940), '9,9 km');
    });

    test('a distance that rounds to 1000 m is written in kilometres', () {
      expect(Fmt.distance(995), '1,0 km');
      expect(Fmt.distance(999.9), '1,0 km');
    });

    test('whole kilometres from 10 km, including what rounds up to 10', () {
      expect(Fmt.distance(9960), '10 km');
      expect(Fmt.distance(10000), '10 km');
      expect(Fmt.distance(12345), '12 km');
    });
  });

  group('duration', () {
    test('rounds up to the minute, one minute at least', () {
      expect(Fmt.duration(Duration.zero), '1 min');
      expect(Fmt.duration(const Duration(seconds: 30)), '1 min');
      expect(Fmt.duration(const Duration(seconds: 61)), '2 min');
      expect(Fmt.duration(const Duration(minutes: 59)), '59 min');
    });

    test('hours with zero-padded minutes', () {
      expect(Fmt.duration(const Duration(minutes: 60)), '1 h');
      expect(Fmt.duration(const Duration(minutes: 59, seconds: 30)), '1 h');
      expect(Fmt.duration(const Duration(minutes: 65)), '1 h 05');
      expect(Fmt.duration(const Duration(hours: 2, minutes: 30)), '2 h 30');
    });
  });

  group('countdown', () {
    test('minutes and seconds, hours when needed', () {
      expect(Fmt.countdown(Duration.zero), '00:00');
      expect(Fmt.countdown(const Duration(minutes: 14, seconds: 32)), '14:32');
      expect(Fmt.countdown(const Duration(hours: 1, minutes: 2, seconds: 5)), '1:02:05');
    });

    test('a negative duration shows zero', () {
      expect(Fmt.countdown(const Duration(seconds: -5)), '00:00');
    });
  });

  group('dates', () {
    final now = DateTime(2026, 12, 12, 10);

    T at<T>(DateTime instant, T Function() body) => withClock(Clock.fixed(instant), body);

    test('time is HH:mm in local time', () {
      expect(Fmt.time(DateTime(2026, 12, 12, 8, 5)), '08:05');
      expect(Fmt.time(DateTime(2026, 12, 12, 23, 59)), '23:59');
    });

    test("day says aujourd'hui, hier, a weekday, or a date with its year", () {
      at(now, () {
        expect(Fmt.day(DateTime(2026, 12, 12, 0, 5)), "aujourd'hui");
        expect(Fmt.day(DateTime(2026, 12, 11, 23, 59)), 'hier');
        expect(Fmt.day(DateTime(2026, 12, 8, 9)), 'mardi 8 décembre');
        expect(Fmt.day(DateTime(2025, 12, 8, 9)), '8 décembre 2025');
      });
    });

    test('day across new year: 31 December is hier on 1 January', () {
      at(DateTime(2027, 1, 1, 9), () {
        expect(Fmt.day(DateTime(2026, 12, 31, 20)), 'hier');
      });
    });

    test('day counts calendar days across a daylight-saving change', () {
      // Europe switched to summer time on Sunday 29 March 2026. In a zone
      // with daylight saving, local midnights of 29 and 30 March are 23 h
      // apart; the count of days must not depend on it.
      at(DateTime(2026, 3, 30, 10), () {
        expect(Fmt.day(DateTime(2026, 3, 30, 1)), "aujourd'hui");
        expect(Fmt.day(DateTime(2026, 3, 29, 12)), 'hier');
        expect(Fmt.day(DateTime(2026, 3, 28, 12)), 'samedi 28 mars');
      });
    });

    test('ago, from the instant to a short date', () {
      at(now, () {
        expect(Fmt.ago(now.subtract(const Duration(seconds: 30))), "à l'instant");
        expect(Fmt.ago(now.add(const Duration(minutes: 1))), "à l'instant");
        expect(Fmt.ago(now.subtract(const Duration(seconds: 50))), 'il y a 1 min');
        expect(Fmt.ago(now.subtract(const Duration(minutes: 3))), 'il y a 3 min');
        expect(Fmt.ago(now.subtract(const Duration(hours: 2, minutes: 10))), 'il y a 2 h');
        expect(Fmt.ago(now.subtract(const Duration(days: 3))), 'il y a 3 j');
        expect(Fmt.ago(now.subtract(const Duration(days: 10))), 'le 2 déc.');
      });
    });

    test('ago takes a UTC instant', () {
      at(now, () {
        expect(Fmt.ago(now.toUtc().subtract(const Duration(minutes: 5))), 'il y a 5 min');
      });
    });

    test('when gives the time today, the short date and time otherwise', () {
      at(now, () {
        expect(Fmt.when(DateTime(2026, 12, 12, 8, 5)), '08:05');
        expect(Fmt.when(DateTime(2026, 12, 11, 8, 5)), '11 déc. 08:05');
      });
    });

    test('dayShort', () {
      expect(Fmt.dayShort(DateTime(2026, 3, 2)), '2 mars');
    });
  });

  group('money', () {
    test('cents to euros, whole amounts without decimals', () {
      expect(Fmt.money(100), '1$_nbsp€');
      expect(Fmt.money(210), '2,10$_nbsp€');
      expect(Fmt.money(5), '0,05$_nbsp€');
      expect(Fmt.money(0), '0$_nbsp€');
    });

    test('groups thousands and keeps the decimals that are not zero', () {
      expect(Fmt.money(123456), '1${_nnbsp}234,56$_nbsp€');
      expect(Fmt.money(100000), '1${_nnbsp}000$_nbsp€');
    });

    test('a negative amount keeps its sign', () {
      expect(Fmt.money(-150), '-1,50$_nbsp€');
    });

    test('another currency', () {
      expect(Fmt.money(2500, currency: 'SEK'), contains('25'));
      expect(Fmt.money(2500, currency: 'SEK'), contains('kr'));
    });

    test('yen: the API sends hundredths too, shown without decimals', () {
      // Toyama's 7-day pass, 1 000 yen on the operator's price list, comes
      // as `price: 100000` (tool/probe/offer_prices.dart, 2026-12-12).
      expect(Fmt.money(100000, currency: 'JPY'), '1${_nnbsp}000$_nbsp¥');
      expect(Fmt.money(50000, currency: 'JPY'), '500$_nbsp¥');
    });
  });

  test('number uses French grouping and decimal comma', () {
    expect(Fmt.number(1234567), '1${_nnbsp}234${_nnbsp}567');
    expect(Fmt.number(3.5), '3,5');
  });
}
