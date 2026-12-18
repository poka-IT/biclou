import 'package:biclou/core/error/failure.dart';
import 'package:biclou/core/kv_store.dart';
import 'package:biclou/data/account/models/common.dart';
import 'package:biclou/data/account/models/trip.dart';
import 'package:biclou/data/api/api_client.dart';
import 'package:biclou/domain/ride_pending.dart';
import 'package:biclou/state/app_lifecycle.dart';
import 'package:biclou/state/ride.dart';
import 'package:biclou/state/ride_pending.dart';
import 'package:biclou/state/ride_unlock.dart';
import 'package:clock/clock.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../domain/ride_builders.dart';
import '../support/builders.dart';
import 'ride_support.dart';

void main() {
  final t0 = DateTime.utc(2026, 12, 12, 9);
  final theStation = station(59, mechanical: 3, docks: 4);
  final theBike = bike(20254, station: 59, stand: 6);
  final theSub = sub('sub-1', PlanType.lt);

  /// Runs [body] in fake time with a container listening to the controller.
  void run(
    FakeRideApi api,
    void Function(FakeAsync async, ProviderContainer c) body, {
    KeyValueStore? prefs,
  }) {
    fakeAsync((async) {
      final c = rideContainer(api, prefs: prefs);
      final sub = c.listen(unlockControllerProvider, (_, _) {});
      async.flushMicrotasks();
      body(async, c);
      sub.close();
      c.dispose();
      async.flushTimers();
    }, initialTime: t0);
  }

  UnlockFlow flow(ProviderContainer c) => c.read(unlockControllerProvider);
  UnlockController ctrl(ProviderContainer c) => c.read(unlockControllerProvider.notifier);

  test('OK: dock window, then the trip confirms the unlock', () {
    final api = FakeRideApi();
    final prefs = MemoryKeyValueStore();
    run(api, prefs: prefs, (async, c) {
      // The record is on disk before the request leaves.
      api.onUnlock = () => expect(PendingWriteStore(prefs).load(), hasLength(1));
      ctrl(c).send(subscription: theSub, station: theStation, bike: theBike);
      expect(flow(c), isA<UnlockSending>());
      async.flushMicrotasks();
      expect(api.unlocks, hasLength(1));
      expect(api.unlocks.single.$1, 'sub-1');
      expect(api.unlocks.single.$2.toJson(), {
        'stationNumber': 59,
        'standNumber': 6,
        'bikeNumber': 20254,
        'typeFrom': 'SMARTPHONE',
      });
      final released = flow(c) as UnlockReleased;
      expect(released.write.standNumber, 6);
      expect(released.dockDeadline, t0.add(const Duration(seconds: 60)));
      expect(PendingWriteStore(prefs).load().single.released, isTrue);

      // No trip yet at 2 s and 5 s.
      async.elapse(const Duration(seconds: 6));
      expect(api.ongoingReads, 2);
      expect(flow(c), isA<UnlockReleased>());

      // The bike leaves the dock; the trip shows up.
      api.ongoing = [
        OngoingTrip(id: 'trip-1', bikeNumber: 20254, startedAt: t0.add(const Duration(seconds: 8))),
      ];
      async.elapse(const Duration(seconds: 5));
      final done = flow(c) as UnlockConfirmed;
      expect(done.tripId, 'trip-1');
      expect(done.rideOngoing, isTrue);
      expect(PendingWriteStore(prefs).load(), isEmpty);
      expect(c.read(ridePendingWritesProvider), isEmpty);

      // Nothing more is read or sent.
      final reads = api.ongoingReads;
      async.elapse(const Duration(minutes: 5));
      expect(api.ongoingReads, reads);
      expect(api.unlocks, hasLength(1));
    });
  });

  test('OK but the bike stays docked: refuted 95 s after the answer, a new slide may go', () {
    final api = FakeRideApi();
    final prefs = MemoryKeyValueStore();
    run(api, prefs: prefs, (async, c) {
      ctrl(c).send(subscription: theSub, station: theStation, bike: theBike);
      async.flushMicrotasks();
      expect(flow(c), isA<UnlockReleased>());
      expect(PendingWriteStore(prefs).load().single.releasedAt, t0);

      async.elapse(const Duration(seconds: 94));
      expect(flow(c), isA<UnlockReleased>());
      async.elapse(const Duration(seconds: 2));
      final r = flow(c) as UnlockRefuted;
      expect(r.wasReleased, isTrue);
      expect(PendingWriteStore(prefs).load(), isEmpty);

      ctrl(c).prepare();
      ctrl(c).send(subscription: theSub, station: theStation, bike: theBike);
      async.flushMicrotasks();
      expect(api.unlocks, hasLength(2));
    });
  });

  test('after a restart, a released unlock keeps its answer time', () {
    final prefs = MemoryKeyValueStore();
    final answeredAt = t0.subtract(const Duration(seconds: 30));
    PendingWriteStore(prefs).add(
      PendingWrite(
        kind: PendingWriteKind.unlock,
        contract: 'toulouse',
        accountId: 'acc-1',
        sentAt: answeredAt.subtract(const Duration(seconds: 2)),
        stationNumber: 59,
        standNumber: 6,
        bikeNumber: 20254,
        released: true,
        releasedAt: answeredAt,
      ),
    );
    run(FakeRideApi(), prefs: prefs, (async, c) {
      final released = flow(c) as UnlockReleased;
      expect(released.answeredAt, answeredAt);
      expect(released.dockDeadline, answeredAt.add(const Duration(seconds: 60)));
    });
  });

  test('uncertain: verifies by reading, never sends again, refutes after 2 min', () {
    final api = FakeRideApi()
      ..unlockAnswer = WriteFailed(
        AppFailure(FailureKind.uncertain, code: 'transactionState.TIME_OUT'),
        certain: false,
      );
    final prefs = MemoryKeyValueStore();
    run(api, prefs: prefs, (async, c) {
      ctrl(c).send(subscription: theSub, station: theStation, bike: theBike);
      async.flushMicrotasks();
      final v = flow(c) as UnlockVerifying;
      expect(v.failure!.code, 'transactionState.TIME_OUT');
      expect(PendingWriteStore(prefs).load().single.failureRef, v.failure!.ref);

      // A second slide is refused while the first is unsettled.
      ctrl(c).send(subscription: theSub, station: theStation, bike: theBike);
      async.flushMicrotasks();
      expect(api.unlocks, hasLength(1));

      async.elapse(const Duration(seconds: 119));
      expect(flow(c), isA<UnlockVerifying>());
      expect(api.ongoingReads, 10); // 2, 5, 10, 15, 20, 30, 40, 50, 60, 70 s
      async.elapse(const Duration(seconds: 2));
      final r = flow(c) as UnlockRefuted;
      expect(r.wasReleased, isFalse);
      expect(PendingWriteStore(prefs).load(), isEmpty);
      expect(api.unlocks, hasLength(1));

      // Settled: a new attempt may go.
      ctrl(c).prepare();
      expect(flow(c), isA<UnlockIdle>());
      api.unlockAnswer = const WriteOk(ReleaseState.ok);
      ctrl(c).send(subscription: theSub, station: theStation, bike: theBike);
      async.flushMicrotasks();
      expect(api.unlocks, hasLength(2));
    });
  });

  test('uncertain, then a finished trip with this bike confirms', () {
    final api = FakeRideApi()
      ..unlockAnswer = WriteFailed(AppFailure(FailureKind.uncertain), certain: false);
    run(api, (async, c) {
      ctrl(c).send(subscription: theSub, station: theStation, bike: theBike);
      async.flushMicrotasks();
      api.finished = [
        Trip(
          id: 'short',
          status: TripStatus.finished,
          bikeNumber: 20254,
          startedAt: t0.add(const Duration(seconds: 10)),
        ),
      ];
      async.elapse(const Duration(seconds: 3));
      final done = flow(c) as UnlockConfirmed;
      expect(done.tripId, 'short');
      expect(done.rideOngoing, isFalse);
    });
  });

  test('a certain refusal clears the record and allows a new slide', () {
    final api = FakeRideApi()
      ..unlockAnswer = WriteFailed(
        AppFailure(FailureKind.business, code: 'trips.exception.invalid.customer.credit'),
        certain: true,
      );
    final prefs = MemoryKeyValueStore();
    run(api, prefs: prefs, (async, c) {
      ctrl(c).send(subscription: theSub, station: theStation, bike: theBike);
      async.flushMicrotasks();
      expect((flow(c) as UnlockFailed).failure.code, 'trips.exception.invalid.customer.credit');
      expect(PendingWriteStore(prefs).load(), isEmpty);
      async.elapse(const Duration(minutes: 3));
      expect(api.ongoingReads, 0);
      ctrl(c).send(subscription: theSub, station: theStation, bike: theBike);
      async.flushMicrotasks();
      expect(api.unlocks, hasLength(2));
    });
  });

  test('failed reads keep the verification going', () {
    final api = FakeRideApi()
      ..unlockAnswer = WriteFailed(AppFailure(FailureKind.uncertain), certain: false);
    run(api, (async, c) {
      ctrl(c).send(subscription: theSub, station: theStation, bike: theBike);
      async.flushMicrotasks();
      api.readFailure = AppFailure(FailureKind.offline);
      async.elapse(const Duration(minutes: 3));
      final v = flow(c) as UnlockVerifying;
      expect(v.readFailure?.kind, FailureKind.offline);
      expect(v.verifier.failedReads, greaterThan(10));
      api.readFailure = null;
      async.elapse(const Duration(seconds: 31));
      expect(flow(c), isA<UnlockRefuted>());
    });
  });

  test('after a restart, a pending unlock is settled on build', () {
    final prefs = MemoryKeyValueStore();
    final sentAt = t0.subtract(const Duration(minutes: 10));
    PendingWriteStore(prefs).add(
      PendingWrite(
        kind: PendingWriteKind.unlock,
        contract: 'toulouse',
        accountId: 'acc-1',
        sentAt: sentAt,
        stationNumber: 59,
        standNumber: 6,
        bikeNumber: 20254,
        failureRef: 'REF123',
      ),
    );
    final api = FakeRideApi()
      ..finished = [
        Trip(
          id: 'old-ride',
          status: TripStatus.finished,
          bikeNumber: 20254,
          startedAt: sentAt.add(const Duration(seconds: 20)),
        ),
      ];
    run(api, prefs: prefs, (async, c) {
      expect(flow(c), isA<UnlockVerifying>());
      // Sliding again is refused before the verification ends.
      ctrl(c).send(subscription: theSub, station: theStation, bike: theBike);
      async.elapse(Duration.zero);
      expect(api.unlocks, isEmpty);
      expect((flow(c) as UnlockConfirmed).tripId, 'old-ride');
      expect(PendingWriteStore(prefs).load(), isEmpty);
    });
  });

  test('a record of another account is not this one', () {
    final prefs = MemoryKeyValueStore();
    PendingWriteStore(prefs).add(
      PendingWrite(
        kind: PendingWriteKind.unlock,
        contract: 'toulouse',
        accountId: 'someone-else',
        sentAt: t0,
        stationNumber: 59,
        bikeNumber: 20254,
      ),
    );
    final api = FakeRideApi();
    run(api, prefs: prefs, (async, c) {
      expect(flow(c), isA<UnlockIdle>());
      expect(api.ongoingReads, 0);
      expect(PendingWriteStore(prefs).load(), hasLength(1));
    });
  });

  test('returning to the front reads at once instead of waiting for a frozen timer', () {
    var now = t0;
    fakeAsync((async) {
      withClock(Clock(() => now), () {
        final api = FakeRideApi();
        final c = rideContainer(api);
        final sub = c.listen(unlockControllerProvider, (_, _) {});
        async.flushMicrotasks();

        ctrl(c).send(subscription: theSub, station: theStation, bike: theBike);
        async.flushMicrotasks();
        expect(flow(c), isA<UnlockReleased>());

        // Phone goes to sleep before the first timer fires; wall clock
        // advances 30 s while monotonic timers stay frozen.
        c.read(appForegroundProvider.notifier).set(false);
        now = t0.add(const Duration(seconds: 30));
        api.ongoing = [
          OngoingTrip(id: 'trip-1', bikeNumber: 20254, startedAt: t0.add(const Duration(seconds: 12))),
        ];

        c.read(appForegroundProvider.notifier).set(true);
        async.flushMicrotasks();
        final done = flow(c) as UnlockConfirmed;
        expect(done.tripId, 'trip-1');
        expect(done.rideOngoing, isTrue);

        sub.close();
        c.dispose();
        async.flushTimers();
      });
    }, initialTime: t0);
  });

  test('an ongoing trip seen by ongoingRides confirms the unlock at once', () {
    final api = FakeRideApi();
    run(api, (async, c) {
      final ridesSub = c.listen(ongoingRidesProvider, (_, _) {});
      async.flushMicrotasks();
      expect(api.ongoingReads, 1);

      ctrl(c).send(subscription: theSub, station: theStation, bike: theBike);
      async.flushMicrotasks();
      expect(flow(c), isA<UnlockReleased>());

      // Another read (e.g. resume invalidation) populates ongoingRides before
      // the unlock timer fires.
      api.ongoing = [
        OngoingTrip(id: 'trip-1', bikeNumber: 20254, startedAt: t0.add(const Duration(seconds: 1))),
      ];
      c.invalidate(ongoingRidesProvider);
      async.elapse(Duration.zero);

      final done = flow(c) as UnlockConfirmed;
      expect(done.tripId, 'trip-1');
      expect(done.rideOngoing, isTrue);
      ridesSub.close();
    });
  });

  test('confirming an ongoing trip hands it to ongoingRides at once without an extra read', () {
    final api = FakeRideApi();
    run(api, (async, c) {
      final ridesSub = c.listen(ongoingRidesProvider, (_, _) {});
      async.flushMicrotasks();
      expect(api.ongoingReads, 1);

      ctrl(c).send(subscription: theSub, station: theStation, bike: theBike);
      async.flushMicrotasks();
      api.ongoing = [
        OngoingTrip(id: 'trip-1', bikeNumber: 20254, startedAt: t0.add(const Duration(seconds: 1))),
      ];

      // Unlock verification reads at +2 s and hands the trips straight to
      // ongoingRides: no second HTTP request, and polling switches to 5 s.
      async.elapse(const Duration(seconds: 2));
      expect(flow(c), isA<UnlockConfirmed>());
      expect(c.read(ongoingRidesProvider).value?.single.id, 'trip-1');
      expect(api.ongoingReads, 2);

      async.elapse(const Duration(seconds: 4));
      expect(api.ongoingReads, 2);
      async.elapse(const Duration(seconds: 1));
      expect(api.ongoingReads, 3, reason: 'switched from 60 s idle to 5 s riding pace');
      ridesSub.close();
    });
  });
}
