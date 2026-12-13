import 'package:biclou/core/error/failure.dart';
import 'package:biclou/data/stations/station.dart';
import 'package:biclou/domain/stations_view.dart';
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/builders.dart';

void main() {
  final t0 = DateTime.utc(2026, 12, 12, 10);

  LiveStatus live(
    int number, {
    int mechanical = 0,
    int electrical = 0,
    int docks = 0,
    bool connected = true,
  }) => LiveStatus(
    number: number,
    mechanical: mechanical,
    electrical: electrical,
    docks: docks,
    installed: true,
    renting: true,
    returning: true,
    connected: connected,
  );

  test('nothing yet: an empty view carrying the first error', () {
    final f = AppFailure(FailureKind.offline);
    final v = mergeStations(networkError: f);
    expect(v.isEmpty, isTrue);
    expect(v.error, same(f));
    expect(v.dataAt, isNull);
  });

  test('the cache shows at once and says so', () {
    final v = mergeStations(cached: Catalog([station(1, mechanical: 2)], t0, fromCache: true));
    expect(v.stations.single.bikes, 2);
    expect(v.fromCache, isTrue);
    expect(v.dataAt, t0);
  });

  test('live counts applied over the cached catalogue: the network has answered', () {
    final v = mergeStations(
      cached: Catalog([station(1, mechanical: 2)], t0, fromCache: true),
      live: LiveFeed(
        byNumber: {1: live(1, mechanical: 6)},
        updatedAt: t0.add(const Duration(hours: 1)),
      ),
      networkError: AppFailure(FailureKind.timeout),
    );
    expect(v.stations.single.mechanical, 6);
    expect(v.fromCache, isFalse);
    expect(v.dataAt, t0.add(const Duration(hours: 1)));
  });

  test('the network catalogue replaces the cache', () {
    final v = mergeStations(
      cached: Catalog([station(1, mechanical: 2)], t0, fromCache: true),
      network: Catalog([station(1, mechanical: 5)], t0.add(const Duration(minutes: 1))),
    );
    expect(v.stations.single.bikes, 5);
    expect(v.fromCache, isFalse);
  });

  test('fresh live counts override the catalogue; missing stations keep theirs', () {
    final v = mergeStations(
      network: Catalog([station(1, mechanical: 5), station(2, electrical: 1)], t0),
      live: LiveFeed(
        byNumber: {1: live(1, electrical: 3, docks: 4)},
        updatedAt: t0.add(const Duration(seconds: 40)),
      ),
    );
    expect(v.byNumber(1)!.mechanical, 0);
    expect(v.byNumber(1)!.electrical, 3);
    expect(v.byNumber(1)!.stands, 4);
    expect(v.byNumber(2)!.electrical, 1);
    expect(v.dataAt, t0.add(const Duration(seconds: 40)));
    expect(v.liveOk, isTrue);
  });

  test('the GBFS card terminals mark their stations; a v4 terminal stays one', () {
    final v = mergeStations(
      network: Catalog([station(1), station(2), station(3, terminal: true)], t0),
      live: LiveFeed(byNumber: {2: live(2, mechanical: 1)}, updatedAt: t0),
      terminals: {2, 9},
    );
    expect([for (final s in v.stations) s.paymentTerminal], [false, true, true]);
    expect(v.byNumber(2)!.mechanical, 1);
  });

  test('without the terminal list, the v4 flag alone decides', () {
    final v = mergeStations(network: Catalog([station(1), station(3, terminal: true)], t0));
    expect([for (final s in v.stations) s.paymentTerminal], [false, true]);
  });

  test('a live feed much older than the catalogue is ignored', () {
    final v = mergeStations(
      network: Catalog([station(1, mechanical: 5)], t0),
      live: LiveFeed(byNumber: {1: live(1)}, updatedAt: t0.subtract(const Duration(minutes: 10))),
    );
    expect(v.byNumber(1)!.mechanical, 5);
    expect(v.dataAt, t0);
  });

  test('test and workshop stations are hidden', () {
    final v = mergeStations(
      network: Catalog([
        station(1),
        station(500, rawName: '00500 - TEST'),
        station(1000, rawName: 'ATELIER'),
      ], t0),
    );
    expect(v.stations.map((s) => s.number), [1]);
  });

  test('a failing live feed is reported while the catalogue stays', () {
    final f = AppFailure(FailureKind.timeout);
    final v = mergeStations(network: Catalog([station(1)], t0), liveError: f);
    expect(v.stations, hasLength(1));
    expect(v.liveOk, isFalse);
    expect(v.error, same(f));
  });

  test('age and staleness follow the clock', () {
    final v = mergeStations(network: Catalog([station(1)], t0));
    withClock(Clock.fixed(t0.add(const Duration(minutes: 2))), () {
      expect(v.age, const Duration(minutes: 2));
      expect(v.isStale, isFalse);
    });
    withClock(Clock.fixed(t0.add(const Duration(minutes: 4))), () {
      expect(v.isStale, isTrue);
    });
  });
}
