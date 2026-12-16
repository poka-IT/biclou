import 'package:biclou/core/kv_store.dart';
import 'package:biclou/core/log/log.dart';
import 'package:biclou/core/ride_alerts.dart';
import 'package:biclou/data/account/models/trip.dart';
import 'package:biclou/domain/stations_view.dart';
import 'package:biclou/state/account.dart';
import 'package:biclou/state/app_lifecycle.dart';
import 'package:biclou/state/environment.dart';
import 'package:biclou/state/ride_alerts.dart';
import 'package:biclou/state/session.dart';
import 'package:biclou/state/stations.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../support/builders.dart';
import '../support/fakes.dart';
import 'ride_support.dart';

void main() {
  final t0 = DateTime.utc(2026, 12, 13, 9);
  final names = StationsView(
    stations: [station(1), station(2)],
    dataAt: null,
    fromCache: false,
    liveOk: true,
  );

  OngoingTrip riding(String id, {Duration ago = const Duration(minutes: 7), int bike = 101}) =>
      OngoingTrip(id: id, bikeNumber: bike, startStation: 1, startedAt: t0.subtract(ago));

  final prefs = MemoryKeyValueStore();
  List<Override> overrides(FakeRideApi api, FakeRideAlerts alerts, {bool signedIn = true}) => [
    preferencesProvider.overrideWithValue(prefs),
    accountKeyProvider.overrideWithValue(
      signedIn ? (contract: api.contract, accountId: api.accountId) : null,
    ),
    accountApiProvider.overrideWithValue(signedIn ? api : null),
    rideAlertsProvider.overrideWithValue(alerts),
    stationsProvider.overrideWith((ref, _) => names),
  ];

  /// A container for [api] with [alerts], the stations named as on a
  /// screen that shows them, and the watcher started as the app starts it.
  ProviderContainer start(FakeRideApi api, FakeRideAlerts alerts) {
    final c = ProviderContainer(overrides: overrides(api, alerts), retry: (_, _) => null);
    c.listen(stationsProvider('toulouse'), (_, _) {});
    c.listen(rideWatcherProvider, (_, _) {});
    return c;
  }

  void stop(ProviderContainer c, FakeAsync async) {
    c.dispose();
    async.flushTimers();
  }

  test('a ride starts: the permission is asked once, then the ride shows', () {
    fakeAsync((async) {
      final api = FakeRideApi()..ongoing = [riding('a')];
      final alerts = FakeRideAlerts();
      final c = start(api, alerts);
      async.flushMicrotasks();

      expect(alerts.permissionRequests, 1);
      expect(
        alerts.riding,
        RidingAlert(
          tripId: 'a',
          startedAt: t0.subtract(const Duration(minutes: 7)),
          bikeNumber: 101,
          startStation: 'Station 1',
        ),
      );

      // Polls of the same ride change nothing.
      async.elapse(const Duration(seconds: 30));
      expect(alerts.calls, ['riding']);
      expect(alerts.permissionRequests, 1);
      stop(c, async);
    }, initialTime: t0);
  });

  test('docked: the end at once, estimated; the ride goes; the history details it', () {
    fakeAsync((async) {
      final api = FakeRideApi()..ongoing = [riding('a')];
      final alerts = FakeRideAlerts();
      final c = start(api, alerts);
      async.flushMicrotasks();

      api.ongoing = const [];
      async.elapse(const Duration(seconds: 10));
      expect(alerts.calls, ['riding', 'docked', 'clear']);
      expect(alerts.riding, isNull);
      final first = alerts.docked.single;
      expect(first.tripId, 'a');
      expect(first.estimated, isTrue);
      expect(first.minutes, 8, reason: '7 min 5 s, rounded up');
      expect(c.read(rideWatcherProvider).ended['a']?.trip.bikeNumber, 101);
      expect(c.read(rideWatcherProvider).endScreenDue, 'a');

      final end = t0.add(const Duration(seconds: 2));
      api.finished = [
        Trip(
          id: 'a',
          status: TripStatus.finished,
          endedAt: end,
          endStation: 2,
          endStand: 4,
          durationMinutes: 8,
        ),
      ];
      async.elapse(const Duration(seconds: 10));
      expect(
        alerts.docked.last,
        DockedAlert(tripId: 'a', minutes: 8, station: 'Station 2', stand: 4, endedAt: end),
      );

      expect(log.recent.lastWhere((e) => e.msg == 'ride end detailed from the history').data, {
        'trip': 'a',
        'seenAfterS': 3,
      }, reason: 'docked at +2 s on the server, seen by the read at +5 s');

      // Found: the history is not read any more.
      final reads = api.finishedReads;
      async.elapse(const Duration(minutes: 1));
      expect(api.finishedReads, reads);
      stop(c, async);
    }, initialTime: t0);
  });

  test('the end screen shown: no longer due', () {
    fakeAsync((async) {
      final api = FakeRideApi()..ongoing = [riding('a')];
      final c = start(api, FakeRideAlerts());
      async.flushMicrotasks();
      api.ongoing = const [];
      async.elapse(const Duration(seconds: 10));
      c.read(rideWatcherProvider.notifier).endScreenShown('a');
      expect(c.read(rideWatcherProvider).endScreenDue, isNull);
      expect(c.read(rideWatcherProvider).ended, contains('a'));
      stop(c, async);
    }, initialTime: t0);
  });

  test('notifications refused: nothing shown, not asked again', () {
    fakeAsync((async) {
      final api = FakeRideApi()..ongoing = [riding('a')];
      final alerts = FakeRideAlerts(granted: false);
      final c = start(api, alerts);
      async.flushMicrotasks();
      api.ongoing = [riding('b', ago: const Duration(minutes: 1))];
      async.elapse(const Duration(seconds: 10));
      api.ongoing = const [];
      async.elapse(const Duration(seconds: 10));

      expect(alerts.permissionRequests, 1);
      expect(alerts.calls, isEmpty);
      expect(c.read(rideWatcherProvider).ended.keys, [
        'a',
        'b',
      ], reason: 'the screens still learn of the ends');
      stop(c, async);
    }, initialTime: t0);
  });

  test("a friend's bike: two bikes; the friend docks, the ride goes on", () {
    fakeAsync((async) {
      final mine = riding('mine', ago: const Duration(minutes: 9));
      final friend = riding('friend', ago: const Duration(minutes: 8), bike: 202);
      final api = FakeRideApi()..ongoing = [mine, friend];
      final alerts = FakeRideAlerts();
      final c = start(api, alerts);
      async.flushMicrotasks();
      expect(alerts.riding?.bikes, 2);
      expect(alerts.riding?.tripId, 'friend', reason: 'the latest started, as the ride screen');

      api.ongoing = [mine];
      async.elapse(const Duration(seconds: 10));
      expect(alerts.docked.single.tripId, 'friend');
      expect(alerts.riding?.tripId, 'mine');
      expect(alerts.riding?.bikes, 1);
      expect(alerts.calls, ['riding', 'docked', 'riding']);
      stop(c, async);
    }, initialTime: t0);
  });

  test('a trip taken for docked comes back: its end is withdrawn', () {
    fakeAsync((async) {
      final api = FakeRideApi()..ongoing = [riding('a')];
      final alerts = FakeRideAlerts();
      final c = start(api, alerts);
      async.flushMicrotasks();
      api.ongoing = const [];
      async.elapse(const Duration(seconds: 10));
      api.ongoing = [riding('a')];
      async.elapse(const Duration(seconds: 60));

      expect(alerts.cancelled, ['a']);
      expect(alerts.riding?.tripId, 'a');
      expect(c.read(rideWatcherProvider).ended, isEmpty);
      expect(c.read(rideWatcherProvider).endScreenDue, isNull);
      stop(c, async);
    }, initialTime: t0);
  });

  test('in front: every 5 s during a ride', () {
    fakeAsync((async) {
      final api = FakeRideApi()..ongoing = [riding('a')];
      final c = start(api, FakeRideAlerts());
      async.flushMicrotasks();
      expect(api.ongoingReads, 1);
      async.elapse(const Duration(seconds: 4));
      expect(api.ongoingReads, 1);
      async.elapse(const Duration(seconds: 1));
      expect(api.ongoingReads, 2);
      stop(c, async);
    }, initialTime: t0);
  });

  test('in the background: every 10 s during a ride, back in front at once', () {
    fakeAsync((async) {
      final api = FakeRideApi()..ongoing = [riding('a')];
      final c = start(api, FakeRideAlerts());
      async.flushMicrotasks();
      expect(api.ongoingReads, 1);

      c.read(appForegroundProvider.notifier).set(false);
      async.elapse(const Duration(seconds: 5));
      expect(api.ongoingReads, 2, reason: 'the timer armed in front');
      async.elapse(const Duration(seconds: 9));
      expect(api.ongoingReads, 2);
      async.elapse(const Duration(seconds: 1));
      expect(api.ongoingReads, 3);

      c.read(appForegroundProvider.notifier).set(true);
      async.elapse(Duration.zero);
      expect(api.ongoingReads, 4);
      stop(c, async);
    }, initialTime: t0);
  });

  test('in the background with no ride: every 5 min', () {
    fakeAsync((async) {
      final api = FakeRideApi();
      final c = start(api, FakeRideAlerts());
      async.flushMicrotasks();
      c.read(appForegroundProvider.notifier).set(false);
      async.elapse(const Duration(seconds: 60));
      expect(api.ongoingReads, 2);
      async.elapse(const Duration(minutes: 4, seconds: 59));
      expect(api.ongoingReads, 2);
      async.elapse(const Duration(seconds: 1));
      expect(api.ongoingReads, 3);
      stop(c, async);
    }, initialTime: t0);
  });

  test('started in the background: asked once back in front', () {
    fakeAsync((async) {
      final api = FakeRideApi();
      final alerts = FakeRideAlerts();
      final c = start(api, alerts);
      async.flushMicrotasks();
      c.read(appForegroundProvider.notifier).set(false);
      api.ongoing = [riding('a')];
      async.elapse(const Duration(seconds: 60));
      expect(alerts.permissionRequests, 0, reason: 'the system cannot ask from the background');
      expect(alerts.riding?.tripId, 'a', reason: 'tried: the system drops it if not allowed');

      c.read(appForegroundProvider.notifier).set(true);
      async.flushMicrotasks();
      expect(alerts.permissionRequests, 1);
      expect(alerts.calls.last, 'riding', reason: 'shown again: the service may start now');
      stop(c, async);
    }, initialTime: t0);
  });

  test('3 h after the start: the ride notification goes, a last one says it is open', () {
    fakeAsync((async) {
      final api = FakeRideApi()
        ..ongoing = [riding('a', ago: const Duration(hours: 2, minutes: 59))];
      final alerts = FakeRideAlerts();
      final c = start(api, alerts);
      async.flushMicrotasks();
      expect(alerts.riding, isNotNull);

      async.elapse(const Duration(minutes: 2));
      expect(alerts.riding, isNull);
      expect(
        alerts.still.single,
        const StillRidingAlert(tripId: 'a', after: Duration(hours: 3), bikeNumber: 101),
      );
      async.elapse(const Duration(minutes: 2));
      expect(alerts.still, hasLength(1));

      // Docked later, in front: the end still shows.
      api.ongoing = const [];
      async.elapse(const Duration(seconds: 10));
      expect(alerts.docked.single.tripId, 'a');
      stop(c, async);
    }, initialTime: t0);
  });

  group('the processor during a ride, out of the front', () {
    test('kept awake until 1 h after the start, free again back in front', () {
      fakeAsync((async) {
        final api = FakeRideApi()..ongoing = [riding('a')];
        final alerts = FakeRideAlerts();
        final c = start(api, alerts);
        async.flushMicrotasks();
        expect(alerts.awake, isEmpty, reason: 'in front, the screen keeps it awake');

        c.read(appForegroundProvider.notifier).set(false);
        async.flushMicrotasks();
        expect(alerts.awake, [const Duration(minutes: 53)], reason: 'started 7 min ago');
        async.elapse(const Duration(seconds: 30));
        expect(alerts.awake, hasLength(1), reason: 'the reads of the same ride change nothing');

        c.read(appForegroundProvider.notifier).set(true);
        async.flushMicrotasks();
        expect(alerts.awake, [const Duration(minutes: 53), null]);
        stop(c, async);
      }, initialTime: t0);
    });

    test('docked: free with the ride gone, the end shown within 10 s', () {
      fakeAsync((async) {
        final api = FakeRideApi()..ongoing = [riding('a')];
        final alerts = FakeRideAlerts();
        final c = start(api, alerts);
        async.flushMicrotasks();
        c.read(appForegroundProvider.notifier).set(false);
        async.elapse(const Duration(seconds: 5));

        api.ongoing = const [];
        async.elapse(const Duration(seconds: 10));
        expect(alerts.docked.single.tripId, 'a');
        expect(alerts.awake, [const Duration(minutes: 53), null]);
        stop(c, async);
      }, initialTime: t0);
    });

    test('from 1 h after the start: free, the follow-up goes on', () {
      fakeAsync((async) {
        final api = FakeRideApi()..ongoing = [riding('a')];
        final alerts = FakeRideAlerts();
        final c = start(api, alerts);
        async.flushMicrotasks();
        c.read(appForegroundProvider.notifier).set(false);
        async.elapse(const Duration(minutes: 53, seconds: 10));
        expect(alerts.awake, [const Duration(minutes: 53), null]);
        expect(alerts.riding, isNotNull);
        stop(c, async);
      }, initialTime: t0);
    });

    test('notifications refused: never kept awake (no service runs)', () {
      fakeAsync((async) {
        final api = FakeRideApi()..ongoing = [riding('a')];
        final alerts = FakeRideAlerts(granted: false);
        final c = start(api, alerts);
        async.flushMicrotasks();
        c.read(appForegroundProvider.notifier).set(false);
        async.elapse(const Duration(seconds: 30));
        expect(alerts.awake, isEmpty);
        stop(c, async);
      }, initialTime: t0);
    });

    test('signing out: free', () {
      fakeAsync((async) {
        final api = FakeRideApi()..ongoing = [riding('a')];
        final alerts = FakeRideAlerts();
        final c = start(api, alerts);
        async.flushMicrotasks();
        c.read(appForegroundProvider.notifier).set(false);
        async.flushMicrotasks();

        c.updateOverrides(overrides(api, alerts, signedIn: false));
        async.flushMicrotasks();
        expect(alerts.awake, [const Duration(minutes: 53), null]);
        stop(c, async);
      }, initialTime: t0);
    });
  });

  test('signing out removes the ride notification', () {
    fakeAsync((async) {
      final api = FakeRideApi()..ongoing = [riding('a')];
      final alerts = FakeRideAlerts();
      final c = start(api, alerts);
      async.flushMicrotasks();
      expect(alerts.riding, isNotNull);

      c.updateOverrides(overrides(api, alerts, signedIn: false));
      async.flushMicrotasks();
      expect(alerts.riding, isNull);
      stop(c, async);
    }, initialTime: t0);
  });
}
