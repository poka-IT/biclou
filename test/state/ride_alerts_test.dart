import 'package:biclou/core/kv_store.dart';
import 'package:biclou/core/log/log.dart';
import 'package:biclou/core/ride_alerts.dart';
import 'package:biclou/data/account/models/common.dart';
import 'package:biclou/data/account/models/trip.dart';
import 'package:biclou/domain/ride_alerts.dart';
import 'package:biclou/domain/stations_view.dart';
import 'package:biclou/state/account.dart';
import 'package:biclou/state/app_lifecycle.dart';
import 'package:biclou/state/environment.dart';
import 'package:biclou/state/ride_alerts.dart';
import 'package:biclou/state/ride_unlock.dart';
import 'package:biclou/state/session.dart';
import 'package:biclou/state/stations.dart';
import 'package:clock/clock.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../domain/ride_builders.dart';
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

  group('unlock to ride to dock with the phone pocketed', () {
    final theStation = station(1, mechanical: 3, docks: 4);
    final theBike = bike(20254, station: 1, stand: 6);
    final theSub = sub('sub-1', PlanType.lt);

    ProviderContainer startFresh(FakeRideApi api, FakeRideAlerts alerts) {
      final freshPrefs = MemoryKeyValueStore();
      final c = ProviderContainer(
        overrides: [
          preferencesProvider.overrideWithValue(freshPrefs),
          accountKeyProvider.overrideWithValue((contract: api.contract, accountId: api.accountId)),
          accountApiProvider.overrideWithValue(api),
          rideAlertsProvider.overrideWithValue(alerts),
          stationsProvider.overrideWith((ref, _) => names),
        ],
        retry: (_, _) => null,
      );
      c.listen(stationsProvider('toulouse'), (_, _) {});
      c.listen(rideWatcherProvider, (_, _) {});
      return c;
    }

    test('starts the foreground service in front, holds the wake lock out of the front, '
        'transitions to riding without stopping the service, and notifies on dock', () {
      fakeAsync((async) {
        final api = FakeRideApi();
        final alerts = FakeRideAlerts();
        final c = startFresh(api, alerts);
        async.flushMicrotasks();
        expect(alerts.calls, isEmpty);

        // User releases the bike while in front: the foreground service starts
        // immediately so Android 12+ will not refuse it once pocketed.
        c
            .read(unlockControllerProvider.notifier)
            .send(subscription: theSub, station: theStation, bike: theBike);
        async.flushMicrotasks();
        expect(alerts.permissionRequests, 1);
        expect(alerts.calls, ['unlocking']);
        expect(alerts.unlocking?.bikeNumber, 20254);
        expect(alerts.unlocking?.standNumber, 6);
        expect(alerts.unlocking?.released, isTrue);
        expect(alerts.awake, isEmpty, reason: 'still in front');

        // User locks the screen and puts the phone away before pulling the bike.
        c.read(appForegroundProvider.notifier).set(false);
        async.flushMicrotasks();
        expect(alerts.awake, [const Duration(seconds: 95) + unlockWakeMargin]);

        // Bike pulled at +12 s; trip appears at +15 s while still in the pocket.
        async.elapse(const Duration(seconds: 12));
        api.ongoing = [
          OngoingTrip(
            id: 'trip-1',
            bikeNumber: 20254,
            startStation: 1,
            startedAt: t0.add(const Duration(seconds: 12)),
          ),
        ];
        async.elapse(const Duration(seconds: 5));

        expect(c.read(unlockControllerProvider), isA<UnlockConfirmed>());
        expect(
          alerts.calls,
          ['unlocking', 'riding'],
          reason: 'transitions in place without stopping the foreground service',
        );
        expect(alerts.riding?.tripId, 'trip-1');
        expect(alerts.awake.last, isNotNull);
        expect(alerts.awake.last!.inMinutes, greaterThanOrEqualTo(59));

        // User rides for 10 min and docks the bike, phone still in the pocket.
        async.elapse(const Duration(minutes: 10));
        api.ongoing = const [];
        async.elapse(const Duration(seconds: 10));

        expect(alerts.calls, ['unlocking', 'riding', 'docked', 'clear']);
        expect(alerts.docked.single.tripId, 'trip-1');
        expect(alerts.riding, isNull);
        expect(alerts.unlocking, isNull);
        expect(alerts.awake.last, isNull);
        expect(c.read(rideWatcherProvider).endScreenDue, 'trip-1');
        stop(c, async);
      }, initialTime: t0);
    });

    test('bike never pulled: refuted unlock stops the service and frees the processor', () {
      fakeAsync((async) {
        final api = FakeRideApi();
        final alerts = FakeRideAlerts();
        final c = startFresh(api, alerts);
        async.flushMicrotasks();

        c
            .read(unlockControllerProvider.notifier)
            .send(subscription: theSub, station: theStation, bike: theBike);
        async.flushMicrotasks();
        c.read(appForegroundProvider.notifier).set(false);
        async.flushMicrotasks();
        expect(alerts.calls, ['unlocking']);
        expect(alerts.awake, hasLength(1));

        async.elapse(const Duration(seconds: 96));
        expect(c.read(unlockControllerProvider), isA<UnlockRefuted>());
        expect(alerts.calls, ['unlocking', 'clear']);
        expect(alerts.unlocking, isNull);
        expect(alerts.awake.last, isNull);
        stop(c, async);
      }, initialTime: t0);
    });

    test('notifications refused during unlock: no service, no wake lock', () {
      fakeAsync((async) {
        final api = FakeRideApi();
        final alerts = FakeRideAlerts(granted: false);
        final c = startFresh(api, alerts);
        async.flushMicrotasks();

        c
            .read(unlockControllerProvider.notifier)
            .send(subscription: theSub, station: theStation, bike: theBike);
        async.flushMicrotasks();
        c.read(appForegroundProvider.notifier).set(false);
        async.flushMicrotasks();

        expect(alerts.permissionRequests, 1);
        expect(alerts.calls, isEmpty);
        expect(alerts.awake, isEmpty);
        stop(c, async);
      }, initialTime: t0);
    });

    test('suspended through the whole ride and dock: back in front settles via history, '
        'notifies docked and schedules the end screen', () {
      var now = t0;
      fakeAsync((async) {
        withClock(Clock(() => now), () {
          final api = FakeRideApi();
          final alerts = FakeRideAlerts();
          final c = startFresh(api, alerts);
          async.flushMicrotasks();

          c
              .read(unlockControllerProvider.notifier)
              .send(subscription: theSub, station: theStation, bike: theBike);
          async.flushMicrotasks();
          c.read(appForegroundProvider.notifier).set(false);
          async.flushMicrotasks();

          // Suspended for 10 min (timers frozen): user rode and docked 1 min ago.
          now = t0.add(const Duration(minutes: 10));
          api.finished = [
            Trip(
              id: 'trip-done',
              status: TripStatus.finished,
              bikeNumber: 20254,
              startedAt: t0.add(const Duration(seconds: 20)),
              endedAt: t0.add(const Duration(minutes: 9)),
              endStation: 2,
              endStand: 4,
              durationMinutes: 9,
            ),
          ];

          c.read(appForegroundProvider.notifier).set(true);
          async.flushMicrotasks();

          expect(c.read(unlockControllerProvider), isA<UnlockConfirmed>());
          expect(alerts.docked.single.tripId, 'trip-done');
          expect(alerts.docked.single.station, 'Station 2');
          expect(alerts.docked.single.minutes, 9);
          expect(c.read(rideWatcherProvider).endScreenDue, 'trip-done');
          stop(c, async);
        });
      }, initialTime: t0);
    });

    test('old finished trip confirmed after a long suspension does not notify or open end screen', () {
      var now = t0;
      fakeAsync((async) {
        withClock(Clock(() => now), () {
          final api = FakeRideApi();
          final alerts = FakeRideAlerts();
          final c = startFresh(api, alerts);
          async.flushMicrotasks();

          c
              .read(unlockControllerProvider.notifier)
              .send(subscription: theSub, station: theStation, bike: theBike);
          async.flushMicrotasks();
          c.read(appForegroundProvider.notifier).set(false);
          async.flushMicrotasks();

          // Suspended for 40 min: trip ended 30 min ago (outside endScreenOpenWindow).
          now = t0.add(const Duration(minutes: 40));
          api.finished = [
            Trip(
              id: 'trip-old',
              status: TripStatus.finished,
              bikeNumber: 20254,
              startedAt: t0.add(const Duration(seconds: 20)),
              endedAt: t0.add(const Duration(minutes: 10)),
              endStation: 2,
              durationMinutes: 10,
            ),
          ];

          c.read(appForegroundProvider.notifier).set(true);
          async.flushMicrotasks();

          expect(c.read(unlockControllerProvider), isA<UnlockConfirmed>());
          expect(alerts.docked, isEmpty);
          expect(c.read(rideWatcherProvider).endScreenDue, isNull);
          stop(c, async);
        });
      }, initialTime: t0);
    });
  });
}
