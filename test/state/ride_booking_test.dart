import 'package:biclou/core/error/failure.dart';
import 'package:biclou/core/kv_store.dart';
import 'package:biclou/data/account/models/booking.dart';
import 'package:biclou/data/account/models/common.dart';
import 'package:biclou/data/api/api_client.dart';
import 'package:biclou/domain/ride_pending.dart';
import 'package:biclou/state/ride_booking.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../domain/ride_builders.dart';
import '../support/builders.dart';
import 'ride_support.dart';

void main() {
  final t0 = DateTime.utc(2026, 12, 12, 9);
  final theStation = station(59, mechanical: 3, docks: 4);
  final theBike = bike(20254, id: 'bike-uuid', station: 59, stand: 6);
  final theSub = sub('sub-1', PlanType.lt);
  final booked = Booking(
    id: 'k1',
    bikeId: 'bike-uuid',
    stationNumber: 59,
    standNumber: 6,
    endTime: t0.add(const Duration(minutes: 15)),
  );

  void run(
    FakeRideApi api,
    void Function(FakeAsync async, ProviderContainer c) body, {
    KeyValueStore? prefs,
  }) {
    fakeAsync((async) {
      final c = rideContainer(api, prefs: prefs);
      final sub = c.listen(bookingControllerProvider, (_, _) {});
      async.flushMicrotasks();
      body(async, c);
      sub.close();
      c.dispose();
      async.flushTimers();
    }, initialTime: t0);
  }

  BookingFlow flow(ProviderContainer c) => c.read(bookingControllerProvider);
  BookingController ctrl(ProviderContainer c) => c.read(bookingControllerProvider.notifier);

  test('a confirmed booking: the request of docs/api.md §6.2', () {
    final api = FakeRideApi()..bookAnswer = WriteOk(booked);
    final prefs = MemoryKeyValueStore();
    run(api, prefs: prefs, (async, c) {
      ctrl(c).send(subscription: theSub, station: theStation, bike: theBike);
      expect(flow(c), isA<BookingSending>());
      async.flushMicrotasks();
      expect(api.bookingsSent.single.toJson(), {
        'stationId': 'id-59',
        'stationNumber': 59,
        'standNumber': 6,
        'subscriptionId': 'sub-1',
        'bikeId': 'bike-uuid',
      });
      expect((flow(c) as BookingDone).booking.id, 'k1');
      expect(PendingWriteStore(prefs).load(), isEmpty);
    });
  });

  test('uncertain: settled by GET /bookings, never sent twice', () {
    final api = FakeRideApi()
      ..bookAnswer = WriteFailed(AppFailure(FailureKind.uncertain), certain: false);
    final prefs = MemoryKeyValueStore();
    run(api, prefs: prefs, (async, c) {
      ctrl(c).send(subscription: theSub, station: theStation, bike: theBike);
      async.flushMicrotasks();
      expect(flow(c), isA<BookingVerifying>());
      expect(PendingWriteStore(prefs).load().single.kind, PendingWriteKind.booking);
      ctrl(c).send(subscription: theSub, station: theStation, bike: theBike);
      async.flushMicrotasks();
      expect(api.bookingsSent, hasLength(1));

      api.bookingList = [booked];
      async.elapse(const Duration(seconds: 2));
      expect((flow(c) as BookingDone).booking.id, 'k1');
      expect((flow(c) as BookingDone).bikeNumber, 20254);
      expect(PendingWriteStore(prefs).load(), isEmpty);
    });
  });

  test('uncertain and absent 10 s after the send: refuted', () {
    final api = FakeRideApi()
      ..bookAnswer = WriteFailed(AppFailure(FailureKind.uncertain), certain: false);
    run(api, (async, c) {
      ctrl(c).send(subscription: theSub, station: theStation, bike: theBike);
      async.flushMicrotasks();
      async.elapse(const Duration(seconds: 6));
      expect(flow(c), isA<BookingVerifying>());
      async.elapse(const Duration(seconds: 5));
      expect(flow(c), isA<BookingRefuted>());
      expect(api.bookingReads, 3);
    });
  });

  test('a certain refusal', () {
    final api = FakeRideApi()
      ..bookAnswer = WriteFailed(
        AppFailure(FailureKind.business, code: 'bookings.exception.not.authorized'),
        certain: true,
      );
    final prefs = MemoryKeyValueStore();
    run(api, prefs: prefs, (async, c) {
      ctrl(c).send(subscription: theSub, station: theStation, bike: theBike);
      async.flushMicrotasks();
      expect((flow(c) as BookingFailed).failure.code, 'bookings.exception.not.authorized');
      expect(PendingWriteStore(prefs).load(), isEmpty);
    });
  });

  test('a bike without a stand cannot be booked', () {
    final api = FakeRideApi()..bookAnswer = WriteOk(booked);
    run(api, (async, c) {
      ctrl(c).send(
        subscription: theSub,
        station: theStation,
        bike: bike(20254, station: 59, stand: null),
      );
      async.flushMicrotasks();
      expect(api.bookingsSent, isEmpty);
    });
  });
}
