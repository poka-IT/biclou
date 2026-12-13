import 'package:biclou/core/json.dart';
import 'package:biclou/data/stations/station.dart';
import 'package:biclou/data/stations/stations_api.dart';
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

import '../../support/fake_http.dart';

List<Json> _rawStations() => asJsonList(readFixtureJson('stations/stations_toulouse.json'));

Json _raw(int number) => _rawStations().firstWhere((s) => s['number'] == number);

Station _station(int number) => Station.fromJson(_raw(number))!;

LiveFeed _feed() => LiveFeed.fromJson(
  (readFixtureJson('stations/gbfs_status_toulouse.json')! as Map).cast<String, Object?>(),
);

LiveStatus _live({
  int number = 1,
  int mechanical = 0,
  int electrical = 0,
  int docks = 0,
  bool installed = true,
  bool renting = true,
  bool returning = true,
  bool connected = true,
  bool? bonus,
  bool? overflow,
  DateTime? lastReported,
}) => LiveStatus(
  number: number,
  mechanical: mechanical,
  electrical: electrical,
  docks: docks,
  installed: installed,
  renting: renting,
  returning: returning,
  connected: connected,
  bonus: bonus,
  overflow: overflow,
  lastReported: lastReported,
);

void main() {
  group('parseStations on the Toulouse capture', () {
    test('keeps every station with a position, test furniture included', () {
      final stations = parseStations(_rawStations());
      expect(stations.map((s) => s.number), [1, 9008, 141, 303, 409, 1031, 1033]);
    });

    test('drops a station placed at 0,0', () {
      expect(Station.fromJson(_raw(1000)), isNull);
    });
  });

  group('Station.fromJson', () {
    test('reads a normal station', () {
      final s = _station(1);
      expect(s.id, '4bd3427b-0119-4aba-a088-8843db5eca7c');
      expect(s.rawName, "00001 - POIDS DE L'HUILE");
      expect(s.name, "Poids de l'Huile");
      expect(s.address, "12 rue du Poids de l'Huile");
      expect(s.position, const LatLng(43.60419, 1.445475));
      expect(s.capacity, 19);
      expect(s.overflowCapacity, 0);
      expect(s.main, const Availability(stands: 15, electrical: 4));
      expect(s.bikes, 4);
      expect(s.electrical, 4);
      expect(s.mechanical, 0);
      expect(s.stands, 15);
      expect(s.lastReport, DateTime.utc(2026, 12, 12, 2, 26, 30));
      expect(s.paymentTerminal, isFalse);
      expect(s.bonus, isFalse);
      expect(s.hasOverflow, isFalse);
      expect(s.isTest, isFalse);
      expect(s.state, StationState.ok);
      expect(s.canRent, isTrue);
      expect(s.canReturn, isTrue);
    });

    test('mechanical and electric bikes add up', () {
      final s = _station(9008);
      expect(s.mechanical, 4);
      expect(s.electrical, 5);
      expect(s.bikes, 9);
    });

    test('inactive or not open is closed: no rent, no return', () {
      for (final n in [141, 303]) {
        final s = _station(n);
        expect(s.state, StationState.closed, reason: '$n');
        expect(s.canRent, isFalse, reason: '$n');
        expect(s.canReturn, isFalse, reason: '$n');
      }
    });

    test('open, active but not connected is offline: return only', () {
      final s = _station(409);
      expect(s.state, StationState.offline);
      expect(s.canRent, isFalse);
      expect(s.canReturn, isTrue);
    });

    test('the 0001-01-01 lastComm of never-connected stations means no report', () {
      // Eight Toulouse stations carry it in the 2026-12-12 capture.
      final s = Station.fromJson({..._raw(409), 'lastComm': '0001-01-01T00:00:00'})!;
      expect(s.lastReport, isNull);
    });

    test('maintenance wins over offline and forbids both', () {
      final s = Station.fromJson({..._raw(409), 'maintenance': true})!;
      expect(s.state, StationState.maintenance);
      expect(s.canRent, isFalse);
      expect(s.canReturn, isFalse);
    });

    test('flags test and workshop furniture', () {
      expect(_station(1031).isTest, isTrue);
      expect(_station(1033).isTest, isTrue);
      expect(_station(1033).name, 'Test Bee');
    });

    test('adds the overflow area to the totals; stands are the docks only', () {
      // Toulouse has no overflow nor bonus station (docs/api.md §9.2): the
      // shape of the real station 1 with both switched on.
      final s = Station.fromJson({
        ..._raw(1),
        'bonus': true,
        'overflow': true,
        'capacity': {'main': 19, 'overflow': 10},
        'availabilities': {
          'main': {
            'stands': 2,
            'bikes': {'mechanical': 7, 'electrical': 10},
          },
          'overflow': {
            'stands': 6,
            'bikes': {'mechanical': 3, 'electrical': 1},
          },
        },
      })!;
      expect(s.bonus, isTrue);
      expect(s.hasOverflow, isTrue);
      expect(s.overflowCapacity, 10);
      expect(s.overflow, const Availability(stands: 6, mechanical: 3, electrical: 1));
      expect(s.total, const Availability(stands: 8, mechanical: 10, electrical: 11));
      expect(s.bikes, 21);
      expect(s.stands, 2);
    });

    test('a sparse record takes safe defaults', () {
      final s = Station.fromJson({
        'number': '42',
        'location': {'latitude': '43.6', 'longitude': 1.44},
      })!;
      expect(s.number, 42);
      expect(s.rawName, '42');
      expect(s.id, '');
      expect(s.address, '');
      expect(s.main, const Availability());
      expect(s.lastReport, isNull);
      expect(s.state, StationState.ok);
    });

    test('no number or no position is no station', () {
      expect(Station.fromJson({'location': _raw(1)['location']}), isNull);
      expect(Station.fromJson({'number': 1}), isNull);
      expect(
        Station.fromJson({
          'number': 1,
          'location': {'latitude': 43.6},
        }),
        isNull,
      );
    });

    test('equality follows what the map shows', () {
      final a = _station(1);
      expect(Station.fromJson(_raw(1)), a);
      expect(Station.fromJson(_raw(1)).hashCode, a.hashCode);
      final fewer = Station.fromJson({
        ..._raw(1),
        'availabilities': {
          'main': {
            'stands': 16,
            'bikes': {'mechanical': 0, 'electrical': 3},
          },
        },
      });
      expect(fewer, isNot(a));
      expect(Station.fromJson({..._raw(1), 'connected': false}), isNot(a));
    });
  });

  group('Availability', () {
    test('a missing block is empty', () {
      expect(Availability.fromJson(null), const Availability());
      expect(Availability.fromJson(const {'stands': 3}), const Availability(stands: 3));
    });

    test('adds up', () {
      const a = Availability(stands: 1, mechanical: 2, electrical: 3);
      expect(a + a, const Availability(stands: 2, mechanical: 4, electrical: 6));
      expect(a.bikes, 5);
    });
  });

  group('LiveFeed.fromJson on the Toulouse capture', () {
    test('indexes stations by number and reads last_updated', () {
      final feed = _feed();
      expect(feed.byNumber.keys, [1, 9008, 141, 303, 409, 1031]);
      expect(feed.updatedAt, DateTime.utc(2026, 12, 12, 8, 29, 52, 630));
    });

    test('reads counts, flags and last_reported', () {
      final live = _feed().byNumber[9008]!;
      expect(live.mechanical, 4);
      expect(live.electrical, 5);
      expect(live.docks, 5);
      expect(live.installed, isTrue);
      expect(live.renting, isTrue);
      expect(live.returning, isTrue);
      expect(live.connected, isTrue);
      expect(live.bonus, isNull);
      expect(live.overflow, isNull);
      expect(live.lastReported, DateTime.utc(2026, 12, 12, 3, 52, 12));

      final workshop = _feed().byNumber[1031]!;
      expect(workshop.renting, isFalse);
      expect(workshop.returning, isTrue);
      expect(workshop.connected, isFalse);
    });

    test('without last_updated, the feed is dated now', () {
      final now = DateTime.utc(2026, 12, 12, 9);
      final feed = withClock(Clock.fixed(now), () => LiveFeed.fromJson(const {}));
      expect(feed.byNumber, isEmpty);
      expect(feed.updatedAt, now);
    });

    test('skips entries without a numeric station_id, sums repeated vehicle types', () {
      final feed = LiveFeed.fromJson({
        'last_updated': '2026-12-12T08:29:52Z',
        'data': {
          'stations': [
            {'station_id': 'abc'},
            {
              'station_id': '7',
              'vehicle_types_available': [
                {'vehicle_type_id': 'mechanical', 'count': 2},
                {'vehicle_type_id': 'mechanical', 'count': 1},
                {'vehicle_type_id': 'cargo', 'count': 5},
              ],
              '_is_bonus': true,
              '_has_overflow': false,
            },
          ],
        },
      });
      final live = feed.byNumber.values.single;
      expect(live.number, 7);
      expect(live.mechanical, 3);
      expect(live.electrical, 0);
      expect(live.bonus, isTrue);
      expect(live.overflow, isFalse);
      expect(live.installed && live.renting && live.returning && live.connected, isTrue);
    });
  });

  group('withLive', () {
    test('replaces the counts and clears the overflow area', () {
      final s = Station.fromJson({
        ..._raw(1),
        'availabilities': {
          'main': {
            'stands': 15,
            'bikes': {'mechanical': 0, 'electrical': 4},
          },
          'overflow': {
            'stands': 2,
            'bikes': {'mechanical': 1, 'electrical': 0},
          },
        },
      })!;
      final merged = s.withLive(_live(mechanical: 3, electrical: 1, docks: 15));
      expect(merged.main, const Availability(stands: 15, mechanical: 3, electrical: 1));
      expect(merged.overflow, const Availability());
      expect(merged.bikes, 4);
      expect(merged.id, s.id);
      expect(merged.name, s.name);
      expect(merged.position, s.position);
      expect(merged.capacity, s.capacity);
    });

    test('the feed decides connected, renting and returning', () {
      final feed = _feed();
      final recovered = _station(409).withLive(feed.byNumber[409]!);
      expect(recovered.state, StationState.ok);
      expect(recovered.canRent, isTrue);

      final workshop = _station(1031).withLive(feed.byNumber[1031]!);
      expect(workshop.state, StationState.offline);
      expect(workshop.canRent, isFalse);
      expect(workshop.canReturn, isTrue);

      final noRent = _station(1).withLive(_live(renting: false));
      expect(noRent.state, StationState.ok);
      expect(noRent.canRent, isFalse);
      expect(noRent.canReturn, isTrue);

      final noReturn = _station(1).withLive(_live(returning: false));
      expect(noReturn.canRent, isTrue);
      expect(noReturn.canReturn, isFalse);
    });

    test('not installed closes the station; installed does not reopen a closed one', () {
      expect(_station(1).withLive(_live(installed: false)).state, StationState.closed);
      expect(_station(141).withLive(_live(number: 141)).state, StationState.closed);
    });

    test('maintenance stays from the catalogue', () {
      final s = Station.fromJson({..._raw(1), 'maintenance': true})!;
      expect(s.withLive(_live()).state, StationState.maintenance);
    });

    test('bonus and overflow come from the feed when it has them', () {
      final s = _station(1);
      expect(s.withLive(_live()).bonus, isFalse);
      expect(s.withLive(_live(bonus: true, overflow: true)).bonus, isTrue);
      expect(s.withLive(_live(bonus: true, overflow: true)).hasOverflow, isTrue);
      final bonus = Station.fromJson({..._raw(1), 'bonus': true})!;
      expect(bonus.withLive(_live()).bonus, isTrue);
    });

    test('last report from the feed, else from the catalogue', () {
      final s = _station(9008);
      expect(s.withLive(_feed().byNumber[9008]!).lastReport, DateTime.utc(2026, 12, 12, 3, 52, 12));
      expect(s.withLive(_live()).lastReport, DateTime.utc(2026, 12, 12, 2, 21, 59));
    });

    test('a merged station differs from the catalogue one when the counts move', () {
      final s = _station(1);
      expect(s.withLive(_live(electrical: 4, docks: 15)), s);
      expect(s.withLive(_live(electrical: 3, docks: 16)), isNot(s));
    });
  });

  group('parseCardTerminals on the Toulouse capture', () {
    test('lists the stations whose rental methods take a card, and only those', () {
      final info = readFixtureJson('stations/gbfs_information_toulouse.json');
      expect(parseCardTerminals(info), {2, 131, 292});
    });

    test('any GBFS card method counts, in any case; others do not', () {
      Json entry(String id, List<String> methods) => {'station_id': id, 'rental_methods': methods};
      final info = {
        'data': {
          'stations': [
            entry('1', ['CREDITCARD']),
            entry('2', ['paypass']),
            entry('3', ['applepay', 'key']),
            entry('4', ['androidpay']),
            entry('5', ['key', 'transitcard', 'accountnumber', 'phone']),
            entry('x', ['creditcard']),
            {'station_id': '6', 'rental_methods': 'creditcard'},
          ],
        },
      };
      expect(parseCardTerminals(info), {1, 2, 3, 4});
    });

    test('anything else is an empty list', () {
      expect(parseCardTerminals(null), isEmpty);
      expect(parseCardTerminals(const []), isEmpty);
      expect(parseCardTerminals(const {'data': {}}), isEmpty);
    });
  });

  group('withPaymentTerminal', () {
    test('marks the terminal and keeps everything else', () {
      final s = _station(1).withLive(_live(electrical: 2, docks: 5, bonus: true));
      expect(s.paymentTerminal, isFalse);
      final marked = s.withPaymentTerminal();
      expect(marked.paymentTerminal, isTrue);
      expect(marked.number, s.number);
      expect(marked.id, s.id);
      expect(marked.name, s.name);
      expect(marked.address, s.address);
      expect(marked.position, s.position);
      expect(marked.main, s.main);
      expect(marked.capacity, s.capacity);
      expect(marked.bonus, isTrue);
      expect(marked.state, s.state);
      expect(marked.lastReport, s.lastReport);
    });

    test('the terminal is part of what the map shows', () {
      final s = _station(1);
      expect(s.withPaymentTerminal(), isNot(s));
    });
  });
}
