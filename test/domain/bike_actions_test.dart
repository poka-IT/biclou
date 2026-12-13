import 'package:biclou/core/geo.dart';
import 'package:biclou/data/account/models/booking.dart';
import 'package:biclou/data/account/models/common.dart';
import 'package:biclou/data/stations/bike.dart';
import 'package:biclou/data/stations/station.dart';
import 'package:biclou/domain/bike_actions.dart';
import 'package:biclou/domain/unlock.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/builders.dart';
import 'ride_builders.dart';

void main() {
  final now = DateTime.utc(2026, 12, 13, 9);

  group('bikeListActions', () {
    final here = station(1, at: capitole, mechanical: 3);

    BikeListActions actions({
      bool signedIn = true,
      Station? at,
      Bike? theBike,
      bool bookingOffered = true,
      Booking? booking,
      bool bookingBusy = false,
    }) => bikeListActions(
      signedIn: signedIn,
      station: at ?? here,
      bike: theBike ?? bike(101),
      bookingOffered: bookingOffered,
      booking: booking,
      bookingBusy: bookingBusy,
      now: now,
    );

    test('a free bike, signed in, in a city with bookings: release, book and report', () {
      final a = actions();
      expect(a.release, isTrue);
      expect(a.book, isTrue);
      expect(a.report, isTrue);
      expect(a.any, isTrue);
    });

    test('signed out: nothing, the tap opens the unlock screen which asks to sign in', () {
      final a = actions(signedIn: false);
      expect(a.release, isFalse);
      expect(a.book, isFalse);
      expect(a.report, isFalse);
      expect(a.any, isFalse);
    });

    test('a city without bookings, or with the booking rule off: no booking', () {
      final a = actions(bookingOffered: false);
      expect(a.release, isTrue);
      expect(a.book, isFalse);
    });

    test('a bike booked by someone else: only the report', () {
      final a = actions(theBike: bike(101, reserved: true));
      expect(a.release, isFalse);
      expect(a.book, isFalse);
      expect(a.report, isTrue);
    });

    test('the bike booked by this account: release, not book again', () {
      final mine = Booking(
        id: 'b1',
        stationNumber: 1,
        standNumber: 6,
        bikeId: 'BIKE-UUID',
        endTime: now.add(const Duration(minutes: 10)),
      );
      final a = actions(theBike: bike(101, reserved: true), booking: mine);
      expect(a.release, isTrue);
      expect(a.book, isFalse);
    });

    test('another running booking of this account: release stays, booking does not', () {
      final other = Booking(
        id: 'b1',
        stationNumber: 2,
        bikeId: 'other-uuid',
        endTime: now.add(const Duration(minutes: 10)),
      );
      final a = actions(booking: other);
      expect(a.release, isTrue);
      expect(a.book, isFalse);
    });

    test('an ended booking does not count', () {
      final ended = Booking(
        id: 'b1',
        stationNumber: 2,
        bikeId: 'other-uuid',
        endTime: now.subtract(const Duration(minutes: 1)),
      );
      expect(actions(booking: ended).book, isTrue);
    });

    test('a booking in flight: no second one', () {
      expect(actions(bookingBusy: true).book, isFalse);
    });

    test('a bike without a stand cannot be booked', () {
      final a = actions(theBike: bike(101, stand: null));
      expect(a.book, isFalse);
      expect(a.release, isTrue);
    });

    test('a bike not available: neither release nor book', () {
      final a = actions(theBike: bike(101, status: BikeStatus.maintenance));
      expect(a.release, isFalse);
      expect(a.book, isFalse);
      expect(a.report, isTrue);
    });

    test('a bike of another station: neither release nor book', () {
      final a = actions(theBike: bike(101, station: 2));
      expect(a.release, isFalse);
      expect(a.book, isFalse);
    });

    test('a station that cannot rent: no release, no booking', () {
      final a = actions(at: station(1, at: capitole, mechanical: 3, renting: false));
      expect(a.release, isFalse);
      expect(a.book, isFalse);
    });
  });

  group('releasesAtOnce', () {
    final here = UserLocation(capitole, accuracy: 10, at: now);
    final asked = now.subtract(const Duration(seconds: 1));

    UnlockAssessment assess({
      List<UserLocation?> fix = const [],
      bool rideOngoing = false,
      bool unlockPending = false,
      Booking? booking,
      bool subscribed = true,
    }) => assessUnlock(
      signedIn: true,
      subscriptions: subscribed ? [sub('s1', PlanType.lt)] : const [],
      station: station(1, at: capitole, mechanical: 3),
      bike: bike(101),
      booking: booking,
      location: fix.isEmpty ? here : fix.single,
      releaseDistance: 200,
      geolocationCheckDisabled: false,
      rideOngoing: rideOngoing,
      unlockPending: unlockPending,
      now: now,
    );

    bool atOnce(
      UnlockAssessment a, {
      bool hasSubscription = true,
      DateTime? lockedUntil,
      DateTime? askedAt,
      bool factsRead = true,
    }) => releasesAtOnce(
      assessment: a,
      hasSubscription: hasSubscription,
      lockedUntil: lockedUntil,
      askedAt: askedAt ?? asked,
      factsRead: factsRead,
      now: now,
    );

    test('next to the station, nothing to say: leaves at once', () {
      expect(atOnce(assess()), isTrue);
    });

    test('a block keeps it for the unlock screen', () {
      expect(atOnce(assess(subscribed: false)), isFalse);
      expect(atOnce(assess(unlockPending: true)), isFalse);
      final far = UserLocation(east(capitole, 1000), accuracy: 10, at: now);
      expect(atOnce(assess(fix: [far])), isFalse);
    });

    test('a warning keeps it for the unlock screen, which shows it', () {
      expect(atOnce(assess(fix: [null])), isFalse, reason: 'position unknown');
      final rough = UserLocation(east(capitole, 300), accuracy: 150, at: now);
      expect(atOnce(assess(fix: [rough])), isFalse, reason: 'position imprecise');
      expect(atOnce(assess(rideOngoing: true)), isFalse, reason: 'ride ongoing');
      final other = Booking(
        id: 'b1',
        stationNumber: 2,
        bikeId: 'other-uuid',
        endTime: now.add(const Duration(minutes: 10)),
      );
      expect(atOnce(assess(booking: other)), isFalse, reason: 'another booking');
    });

    test('no subscription chosen: no', () {
      expect(atOnce(assess(), hasSubscription: false), isFalse);
    });

    test("the server's lock between two unlocks: no until it ends", () {
      expect(atOnce(assess(), lockedUntil: now.add(const Duration(seconds: 30))), isFalse);
      expect(atOnce(assess(), lockedUntil: now), isTrue);
      expect(atOnce(assess(), lockedUntil: now.subtract(const Duration(seconds: 1))), isTrue);
    });

    test('the booking or the trips could not be read: no', () {
      expect(atOnce(assess(), factsRead: false), isFalse);
    });

    test('too long after the gesture: the unlock screen waits for its own swipe', () {
      expect(atOnce(assess(), askedAt: now.subtract(quickReleaseWindow)), isFalse);
      expect(
        atOnce(
          assess(),
          askedAt: now.subtract(quickReleaseWindow - const Duration(milliseconds: 1)),
        ),
        isTrue,
      );
    });

    test('a gesture dated after now (clock moved back): no', () {
      expect(atOnce(assess(), askedAt: now.add(const Duration(seconds: 1))), isFalse);
    });
  });
}
