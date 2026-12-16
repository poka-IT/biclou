import 'package:biclou/data/account/models/booking.dart';
import 'package:biclou/data/account/models/common.dart';
import 'package:biclou/data/account/models/subscription.dart';
import 'package:biclou/data/account/models/trip.dart';
import 'package:biclou/data/stations/bike.dart';
import 'package:biclou/domain/ride.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/builders.dart';
import 'ride_builders.dart';

void main() {
  final now = DateTime.utc(2026, 12, 12, 9);

  group('end of a ride (docs/api.md §6.3)', () {
    test('the followed trip left the ongoing list', () {
      const t = OngoingTrip(id: 't1', bikeNumber: 20254);
      expect(rideEnded('t1', const [t]), isFalse);
      expect(rideEnded('t1', const []), isTrue);
      expect(rideEnded('t1', const [OngoingTrip(id: 't2')]), isTrue);
    });

    test('the most recent ongoing trip', () {
      final a = OngoingTrip(id: 'a', startedAt: now.subtract(const Duration(minutes: 9)));
      final b = OngoingTrip(id: 'b', startedAt: now.subtract(const Duration(minutes: 2)));
      expect(currentTrip([a, b])!.id, 'b');
      expect(currentTrip(const []), isNull);
    });

    group('lookupEndedTrip', () {
      final seen = now;
      final done = Trip(id: 't1', status: TripStatus.finished, endedAt: now);

      test('found in the history', () {
        final r = lookupEndedTrip(tripId: 't1', history: [done], since: seen, now: seen);
        expect(r.trip, done);
        expect(r.givenUp, isFalse);
      });

      test('absent: retry for 2 minutes, then give up', () {
        final early = lookupEndedTrip(
          tripId: 't1',
          history: const [],
          since: seen,
          now: seen.add(const Duration(seconds: 50)),
        );
        expect(early.trip, isNull);
        expect(early.givenUp, isFalse);
        expect(early.retryIn, rideEndHistoryRetry);
        final late = lookupEndedTrip(
          tripId: 't1',
          history: const [],
          since: seen,
          now: seen.add(const Duration(minutes: 2)),
        );
        expect(late.givenUp, isTrue);
        expect(late.retryIn, isNull);
      });
    });
  });

  group('rating window (docs/api.md §6.4)', () {
    Trip trip({
      bool? rated = false,
      DateTime? end,
      int? bikeNumber = 20254,
      TripStatus status = TripStatus.finished,
    }) => Trip(
      id: 't',
      status: status,
      isRated: rated,
      endedAt: end ?? now.subtract(const Duration(minutes: 5)),
      bikeNumber: bikeNumber,
    );

    test('a finished, unrated trip ended less than 3 h ago', () {
      expect(canRate(trip(), now), isTrue);
    });

    test('not when rated, too old, without a bike, or unfinished', () {
      expect(canRate(trip(rated: true), now), isFalse);
      expect(canRate(trip(rated: null), now), isFalse);
      expect(canRate(trip(end: now.subtract(const Duration(hours: 3))), now), isFalse);
      expect(canRate(trip(bikeNumber: null), now), isFalse);
      expect(canRate(trip(status: TripStatus.started), now), isFalse);
    });

    test('the invitation comes from the last trip only', () {
      final last = Trip(
        id: 'last',
        status: TripStatus.finished,
        isRated: true,
        endedAt: now.subtract(const Duration(minutes: 3)),
        bikeNumber: 1,
      );
      final before = Trip(
        id: 'before',
        status: TripStatus.finished,
        isRated: false,
        endedAt: now.subtract(const Duration(minutes: 30)),
        bikeNumber: 2,
      );
      expect(ratingInvitation([last, before], now), isNull);
      expect(ratingInvitation([before], now)!.id, 'before');
      expect(ratingInvitation(const [], now), isNull);
    });

    test('none for the trip dismissed from the map; the next trip invites again', () {
      final last = Trip(
        id: 'last',
        status: TripStatus.finished,
        isRated: false,
        endedAt: now.subtract(const Duration(minutes: 3)),
        bikeNumber: 1,
      );
      expect(ratingInvitation([last], now, dismissed: 'last'), isNull);
      expect(ratingInvitation([last], now, dismissed: 'before')!.id, 'last');
    });
  });

  group('assessBooking (docs/api.md §6.2)', () {
    final usable = [
      const Subscription(
        id: 's',
        type: PlanType.lt,
        periods: [SubscriptionPeriod(id: 'p')],
      ),
    ];

    BookingAssessment assess({
      bool offered = true,
      int? cost = 10,
      bool signedIn = true,
      int? balance = 25,
      List<Subscription>? subs,
      Booking? active,
      Bike? theBike,
      bool pending = false,
    }) => assessBooking(
      contractOffersBooking: offered,
      cost: cost,
      signedIn: signedIn,
      balance: balance,
      subscriptions: subs ?? usable,
      activeBooking: active,
      bike: theBike ?? bike(20254, station: 1),
      stationNumber: 1,
      bookingPending: pending,
      now: now,
    );

    test('everything in place', () {
      final a = assess();
      expect(a.offered, isTrue);
      expect(a.canBook, isTrue);
      expect(a.cost, 10);
    });

    test('not offered without the contract feature or the BIKE_BOOKING rule', () {
      expect(assess(offered: false).offered, isFalse);
      expect(assess(cost: null).offered, isFalse);
    });

    test('blocks', () {
      expect(assess(signedIn: false).blocks, contains(BookingBlock.signedOut));
      expect(assess(balance: 9).blocks, contains(BookingBlock.notEnoughPoints));
      expect(assess(subs: const []).blocks, contains(BookingBlock.noSubscription));
      final running = Booking(id: 'k', endTime: now.add(const Duration(minutes: 3)));
      expect(assess(active: running).blocks, contains(BookingBlock.alreadyBooked));
      expect(
        assess(theBike: bike(20254, reserved: true)).blocks,
        contains(BookingBlock.bikeNotFree),
      );
      expect(assess(theBike: bike(20254, stand: null)).blocks, contains(BookingBlock.bikeNotFree));
      expect(assess(pending: true).blocks, contains(BookingBlock.pending));
    });

    test('an unknown balance does not block, the server decides', () {
      expect(assess(balance: null).blocks, isEmpty);
    });

    test('a finished booking does not block', () {
      final old = Booking(id: 'k', endTime: now.subtract(const Duration(seconds: 1)));
      expect(assess(active: old).blocks, isEmpty);
    });
  });

  group('judgeBooking (docs/api.md §4.4)', () {
    final sent = now;

    test('a booking of this bike confirms', () {
      final v = judgeBooking(
        sentAt: sent,
        bikeId: 'B-UUID',
        readAt: sent.add(const Duration(seconds: 3)),
        bookings: [const Booking(id: 'k', bikeId: 'b-uuid', stationNumber: 1)],
      );
      expect(v.verdict, BookingVerdict.confirmed);
      expect(v.booking!.id, 'k');
    });

    test('absent at a read 10 s after the send refutes; earlier stays pending', () {
      expect(
        judgeBooking(
          sentAt: sent,
          bikeId: 'x',
          readAt: sent.add(const Duration(seconds: 5)),
          bookings: const [],
        ).verdict,
        BookingVerdict.pending,
      );
      expect(
        judgeBooking(
          sentAt: sent,
          bikeId: 'x',
          readAt: sent.add(const Duration(seconds: 10)),
          bookings: const [],
        ).verdict,
        BookingVerdict.refuted,
      );
    });

    test('read schedule', () {
      expect(nextBookingRead(sentAt: sent), sent.add(const Duration(seconds: 2)));
      expect(
        nextBookingRead(sentAt: sent, lastReadAt: sent.add(const Duration(seconds: 2))),
        sent.add(const Duration(seconds: 5)),
      );
      expect(
        nextBookingRead(sentAt: sent, lastReadAt: sent.add(const Duration(seconds: 12))),
        sent.add(const Duration(seconds: 42)),
      );
    });
  });

  group('arrivalCandidates', () {
    test('stations that take bikes near the destination, nearest first', () {
      final list = arrivalCandidates(
        stations: [
          station(1, at: east(capitole, 300), docks: 4),
          station(2, at: east(capitole, 100), docks: 0),
          station(3, at: east(capitole, 150), docks: 9),
          station(4, at: east(capitole, 50), docks: 7, returning: false),
          station(5, at: east(capitole, 80), docks: 2),
        ],
        destination: capitole,
        exclude: 5,
      );
      expect(list.map((s) => s.station.number), [3, 1]);
      expect(list.first.available, 9);
    });
  });
}
