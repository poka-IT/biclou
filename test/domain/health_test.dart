import 'package:biclou/core/error/failure.dart';
import 'package:biclou/data/stations/station.dart';
import 'package:biclou/domain/health.dart';
import 'package:biclou/domain/stations_view.dart';
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/builders.dart';

void main() {
  final now = DateTime.utc(2026, 12, 12, 10);
  final fresh = now.subtract(const Duration(seconds: 30));
  final old = now.subtract(const Duration(minutes: 10));

  ServiceHealth assess(StationsView view, {bool maintenance = false}) =>
      withClock(Clock.fixed(now), () => assessHealth(view, contractInMaintenance: maintenance));

  final healthy = [for (var i = 1; i <= 30; i++) station(i, mechanical: 3, docks: 4)];

  test('all fine', () {
    final h = assess(mergeStations(network: Catalog(healthy, fresh)));
    expect(h.level, HealthLevel.ok);
    expect(h.total, 30);
    expect(h.offline, 0);
    expect(h.closed, 0);
  });

  test('the operator\'s maintenance flag wins over everything', () {
    final h = assess(
      mergeStations(networkError: AppFailure(FailureKind.offline)),
      maintenance: true,
    );
    expect(h.level, HealthLevel.maintenance);
  });

  test('no data and no network: the phone is offline', () {
    final h = assess(mergeStations(networkError: AppFailure(FailureKind.offline)));
    expect(h.level, HealthLevel.offline);
  });

  test('no data and the servers fail: the service is down', () {
    final h = assess(mergeStations(networkError: AppFailure(FailureKind.serviceDown)));
    expect(h.level, HealthLevel.serviceDown);
  });

  test('old data and a failing source: says which side fails', () {
    expect(
      assess(
        mergeStations(network: Catalog(healthy, old), liveError: AppFailure(FailureKind.timeout)),
      ).level,
      HealthLevel.offline,
    );
    expect(
      assess(
        mergeStations(
          network: Catalog(healthy, old),
          liveError: AppFailure(FailureKind.serviceDown),
        ),
      ).level,
      HealthLevel.serviceDown,
    );
  });

  test('one failed refresh on fresh data changes nothing', () {
    final h = assess(
      mergeStations(network: Catalog(healthy, fresh), liveError: AppFailure(FailureKind.timeout)),
    );
    expect(h.level, HealthLevel.ok);
  });

  test('cache only', () {
    final h = assess(mergeStations(cached: Catalog(healthy, fresh, fromCache: true)));
    expect(h.level, HealthLevel.cached);
  });

  test('an old cached catalogue under fresh live counts: no banner', () {
    final counts = {
      for (final s in healthy)
        s.number: LiveStatus(
          number: s.number,
          mechanical: 1,
          electrical: 1,
          docks: 5,
          installed: true,
          renting: true,
          returning: true,
          connected: true,
        ),
    };
    final h = assess(
      mergeStations(
        cached: Catalog(healthy, now.subtract(const Duration(hours: 2)), fromCache: true),
        live: LiveFeed(byNumber: counts, updatedAt: fresh),
        networkError: AppFailure(FailureKind.timeout),
      ),
    );
    expect(h.level, HealthLevel.ok);
  });

  test('old data without error', () {
    final h = assess(mergeStations(network: Catalog(healthy, old)));
    expect(h.level, HealthLevel.stale);
  });

  test('more than 15 % of stations offline or closed: the network is degraded', () {
    final stations = [
      ...healthy.take(24),
      for (var i = 100; i < 103; i++) station(i, connected: false),
      for (var i = 200; i < 202; i++) station(i, open: false),
      station(300, maintenance: true),
    ];
    final h = assess(mergeStations(network: Catalog(stations, fresh)));
    expect(h.level, HealthLevel.degraded);
    expect(h.offline, 3);
    expect(h.closed, 3);
  });

  test('no station in service: the network is out of service, whatever its size', () {
    // Lillestrøm in winter (2026-12-13): six stations in maintenance, one
    // that does not report.
    final small = [
      for (var i = 1; i <= 6; i++) station(i, maintenance: true),
      station(7, connected: false),
    ];
    final h = assess(mergeStations(network: Catalog(small, fresh)));
    expect(h.level, HealthLevel.noService);
    expect(h.closed, 6);
    expect(h.offline, 1);
    // Mulhouse, Nantes, Cergy: every station closed.
    final closed = [for (var i = 1; i <= 41; i++) station(i, open: false)];
    expect(assess(mergeStations(network: Catalog(closed, fresh))).level, HealthLevel.noService);
  });

  test('one station in service and the network is not out of service', () {
    final stations = [for (var i = 1; i <= 40; i++) station(i, open: false), station(41)];
    expect(assess(mergeStations(network: Catalog(stations, fresh))).level, HealthLevel.degraded);
  });

  test('every station silent but none closed: the stations do not report, still degraded', () {
    final stations = [for (var i = 1; i <= 30; i++) station(i, connected: false)];
    expect(assess(mergeStations(network: Catalog(stations, fresh))).level, HealthLevel.degraded);
  });

  test('the data says more than the stations: a failing source wins over a closed network', () {
    final closed = [for (var i = 1; i <= 30; i++) station(i, open: false)];
    expect(
      assess(
        mergeStations(network: Catalog(closed, old), liveError: AppFailure(FailureKind.offline)),
      ).level,
      HealthLevel.offline,
    );
  });

  test('a small network is never called degraded', () {
    final stations = [station(1), station(2, connected: false), station(3, open: false)];
    expect(assess(mergeStations(network: Catalog(stations, fresh))).level, HealthLevel.ok);
  });
}
