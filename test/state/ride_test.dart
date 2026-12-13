import 'package:biclou/core/kv_store.dart';
import 'package:biclou/data/account/models/booking.dart';
import 'package:biclou/data/account/models/trip.dart';
import 'package:biclou/state/account.dart';
import 'package:biclou/state/environment.dart';
import 'package:biclou/state/ride.dart';
import 'package:biclou/state/session.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ride_support.dart';

void main() {
  final t0 = DateTime.utc(2026, 12, 12, 9);

  test('currentRide: every 10 s during a ride, every 60 s otherwise', () {
    final api = FakeRideApi();
    fakeAsync((async) {
      final c = rideContainer(api);
      final sub = c.listen(currentRideProvider, (_, _) {});
      async.flushMicrotasks();
      expect(c.read(currentRideProvider).value, isNull);
      expect(api.ongoingReads, 1);
      async.elapse(const Duration(seconds: 59));
      expect(api.ongoingReads, 1);
      api.ongoing = [OngoingTrip(id: 't', bikeNumber: 1, startedAt: t0)];
      async.elapse(const Duration(seconds: 1));
      expect(api.ongoingReads, 2);
      expect(c.read(currentRideProvider).value!.id, 't');
      async.elapse(const Duration(seconds: 10));
      expect(api.ongoingReads, 3);
      sub.close();
      c.dispose();
      async.flushTimers();
    }, initialTime: t0);
  });

  test('signed out: no ride, no read', () async {
    final api = FakeRideApi();
    final c = ProviderContainer(
      overrides: [
        preferencesProvider.overrideWithValue(MemoryKeyValueStore()),
        accountKeyProvider.overrideWithValue(null),
        accountApiProvider.overrideWithValue(null),
      ],
      retry: (_, _) => null,
    );
    addTearDown(c.dispose);
    expect(await c.read(currentRideProvider.future), isNull);
    expect(await c.read(rideBookingProvider(true).future), isNull);
    expect(api.ongoingReads, 0);
  });

  test('rideBooking: none read when the contract has no booking', () async {
    final api = FakeRideApi()
      ..bookingList = [Booking(id: 'k', endTime: DateTime.now().add(const Duration(minutes: 5)))];
    final c = rideContainer(api);
    addTearDown(c.dispose);
    expect(await c.read(rideBookingProvider(false).future), isNull);
    expect(api.bookingReads, 0);
  });

  test('endedTrip: reads the history until the trip appears', () {
    final api = FakeRideApi();
    fakeAsync((async) {
      final c = rideContainer(api);
      final sub = c.listen(endedTripProvider('t1'), (_, _) {});
      async.flushMicrotasks();
      expect(c.read(endedTripProvider('t1')).value!.trip, isNull);
      api.finished = [Trip(id: 't1', status: TripStatus.finished, endedAt: t0)];
      async.elapse(const Duration(seconds: 10));
      expect(c.read(endedTripProvider('t1')).value!.trip!.id, 't1');
      final reads = api.finishedReads;
      async.elapse(const Duration(minutes: 1));
      expect(api.finishedReads, reads);
      sub.close();
      c.dispose();
      async.flushTimers();
    }, initialTime: t0);
  });

  test('rideRatingInvitation: the last trip, unrated, ended less than 3 h ago', () {
    final api = FakeRideApi()
      ..finished = [
        Trip(
          id: 'last',
          status: TripStatus.finished,
          isRated: false,
          bikeNumber: 7,
          endedAt: t0.subtract(const Duration(hours: 1)),
        ),
      ];
    fakeAsync((async) {
      final c = rideContainer(api);
      final sub = c.listen(rideRatingInvitationProvider, (_, _) {});
      async.flushMicrotasks();
      expect(c.read(rideRatingInvitationProvider).value!.id, 'last');
      async.elapse(const Duration(hours: 2, seconds: 1));
      expect(c.read(rideRatingInvitationProvider).value, isNull);
      sub.close();
      c.dispose();
      async.flushTimers();
    }, initialTime: t0);
  });
}
