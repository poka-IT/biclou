import 'package:biclou/core/geo.dart';
import 'package:biclou/data/account/models/booking.dart';
import 'package:biclou/data/account/models/common.dart';
import 'package:biclou/data/account/models/subscription.dart';
import 'package:biclou/data/account/models/trip.dart';
import 'package:biclou/data/stations/bike.dart';
import 'package:biclou/domain/planner.dart';
import 'package:biclou/domain/unlock.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/builders.dart';
import 'ride_builders.dart';

void main() {
  final now = DateTime.utc(2026, 12, 12, 9);
  final here = UserLocation(capitole, accuracy: 10, at: now);
  final usable = [sub('s1', PlanType.lt)];

  UnlockAssessment assess({
    bool signedIn = true,
    List<Subscription>? subscriptions,
    int stationNumber = 1,
    bool canRent = true,
    Bike? theBike,
    bool noBike = false,
    Booking? booking,
    UserLocation? location,
    bool noLocation = false,
    int limit = 200,
    bool checkDisabled = false,
    bool rideOngoing = false,
    bool unlockPending = false,
  }) => assessUnlock(
    signedIn: signedIn,
    subscriptions: subscriptions ?? usable,
    station: station(stationNumber, at: capitole, mechanical: 3, renting: canRent),
    bike: noBike ? null : theBike ?? bike(20254),
    booking: booking,
    location: noLocation ? null : location ?? here,
    releaseDistance: limit,
    geolocationCheckDisabled: checkDisabled,
    rideOngoing: rideOngoing,
    unlockPending: unlockPending,
    now: now,
  );

  group('assessUnlock', () {
    test('a free bike at a renting station, next to it: can send', () {
      final a = assess();
      expect(a.canSend, isTrue);
      expect(a.blocks, isEmpty);
      expect(a.warnings, isEmpty);
      expect(a.metres, lessThan(1));
    });

    test('signed out blocks', () {
      expect(assess(signedIn: false).blocks, contains(UnlockBlock.signedOut));
    });

    test('no usable subscription blocks', () {
      expect(assess(subscriptions: const []).blocks, contains(UnlockBlock.noSubscription));
    });

    test('a station that cannot rent blocks', () {
      expect(assess(canRent: false).blocks, contains(UnlockBlock.stationCannotRent));
    });

    test('a bike no longer at this station blocks', () {
      expect(assess(noBike: true).blocks, contains(UnlockBlock.bikeGone));
      expect(assess(theBike: bike(20254, station: 2)).blocks, contains(UnlockBlock.bikeGone));
    });

    test('a bike not available blocks', () {
      expect(
        assess(theBike: bike(20254, status: BikeStatus.rented)).blocks,
        contains(UnlockBlock.bikeUnavailable),
      );
    });

    test('a bike reserved by someone else blocks; my own booking does not', () {
      final reserved = bike(20254, id: 'b-1', reserved: true);
      expect(assess(theBike: reserved).blocks, contains(UnlockBlock.bikeReserved));
      final mine = Booking(
        id: 'k',
        bikeId: 'B-1',
        stationNumber: 1,
        endTime: now.add(const Duration(minutes: 5)),
      );
      final a = assess(theBike: reserved, booking: mine);
      expect(a.blocks, isEmpty);
      expect(a.bookedByMe, isTrue);
    });

    test('a booking on another bike warns, the server may refuse', () {
      final other = Booking(
        id: 'k',
        bikeId: 'b-2',
        stationNumber: 7,
        standNumber: 3,
        endTime: now.add(const Duration(minutes: 5)),
      );
      final a = assess(booking: other);
      expect(a.canSend, isTrue);
      expect(a.warnings, contains(UnlockWarning.otherBooking));
    });

    test('an expired booking is ignored', () {
      final old = Booking(
        id: 'k',
        bikeId: 'b-2',
        endTime: now.subtract(const Duration(minutes: 1)),
      );
      expect(assess(booking: old).warnings, isEmpty);
    });

    test('farther than the release distance blocks', () {
      final far = UserLocation(east(capitole, 450), accuracy: 15, at: now);
      final a = assess(location: far);
      expect(a.blocks, contains(UnlockBlock.tooFar));
      expect(a.metres, closeTo(450, 2));
      expect(a.limit, 200);
    });

    test('beyond the distance but within the accuracy only warns', () {
      final vague = UserLocation(east(capitole, 260), accuracy: 120, at: now);
      final a = assess(location: vague);
      expect(a.blocks, isEmpty);
      expect(a.warnings, contains(UnlockWarning.positionImprecise));
    });

    test('an unknown or stale position warns, never blocks', () {
      expect(assess(noLocation: true).warnings, contains(UnlockWarning.positionUnknown));
      final stale = UserLocation(
        east(capitole, 5000),
        accuracy: 10,
        at: now.subtract(const Duration(minutes: 3)),
      );
      final a = assess(location: stale);
      expect(a.blocks, isEmpty);
      expect(a.warnings, contains(UnlockWarning.positionUnknown));
    });

    test('geolocation.check.disabled skips the distance rule', () {
      final far = UserLocation(east(capitole, 3000), accuracy: 10, at: now);
      final a = assess(location: far, checkDisabled: true);
      expect(a.blocks, isEmpty);
      expect(a.warnings, isEmpty);
      expect(a.distanceChecked, isFalse);
      expect(assess(noLocation: true, checkDisabled: true).warnings, isEmpty);
    });

    test('an ongoing ride warns', () {
      expect(assess(rideOngoing: true).warnings, contains(UnlockWarning.rideOngoing));
    });

    test('an unlock awaiting its verification blocks a second send', () {
      final a = assess(unlockPending: true);
      expect(a.canSend, isFalse);
      expect(a.blocks, contains(UnlockBlock.pending));
    });
  });

  group('defaultSubscription', () {
    test('none', () => expect(defaultSubscription(const [], now), isNull));

    test('a yearly subscription first', () {
      final subs = [
        sub('t', PlanType.ct, end: DateTime.utc(2027)),
        sub('y', PlanType.lt, end: DateTime.utc(2026, 12, 20)),
      ];
      expect(defaultSubscription(subs, now)!.id, 'y');
    });

    test('then the one whose current period ends last', () {
      final subs = [
        sub('a', PlanType.ct, end: DateTime.utc(2026, 12, 13)),
        sub('b', PlanType.st, end: DateTime.utc(2026, 12, 14)),
      ];
      expect(defaultSubscription(subs, now)!.id, 'b');
    });
  });

  group('unlock verification schedule', () {
    final sent = DateTime.utc(2026, 12, 12, 9);

    test('reads at 2, 5, 10, 15, 20, 30, 40, 50, 60, 70 and 120 s, then every 30 s', () {
      final at = <int>[];
      DateTime? last;
      for (var i = 0; i < 14; i++) {
        final next = nextUnlockRead(sentAt: sent, lastReadAt: last);
        at.add(next.difference(sent).inSeconds);
        last = next;
      }
      expect(at, [2, 5, 10, 15, 20, 30, 40, 50, 60, 70, 120, 150, 180, 210]);
    });

    test('a late read resumes at the next instant of the schedule', () {
      final next = nextUnlockRead(sentAt: sent, lastReadAt: sent.add(const Duration(seconds: 33)));
      expect(next, sent.add(const Duration(seconds: 40)));
    });
  });

  group('judgeUnlock', () {
    final sent = DateTime.utc(2026, 12, 12, 9);
    final attempt = UnlockAttempt(
      sentAt: sent,
      stationNumber: 1,
      standNumber: 6,
      bikeNumber: 20254,
    );
    OngoingTrip ongoing(int bike, DateTime start) => OngoingTrip(
      id: 'trip-$bike',
      status: TripStatus.started,
      bikeNumber: bike,
      startedAt: start,
    );
    Trip finished(int? bike, DateTime start) => Trip(
      id: 'done-$bike',
      status: TripStatus.finished,
      bikeNumber: bike,
      startedAt: start,
      endedAt: start.add(const Duration(minutes: 3)),
    );

    test('an ongoing trip with this bike confirms', () {
      final v = judgeUnlock(
        attempt: attempt,
        readAt: sent.add(const Duration(seconds: 15)),
        ongoing: [ongoing(20254, sent.add(const Duration(seconds: 12)))],
      );
      expect(v.verdict, UnlockVerdict.confirmed);
      expect(v.tripId, 'trip-20254');
      expect(v.rideOngoing, isTrue);
    });

    test('a little clock skew is tolerated (2 min before the send)', () {
      final v = judgeUnlock(
        attempt: attempt,
        readAt: sent.add(const Duration(seconds: 15)),
        ongoing: [ongoing(20254, sent.subtract(const Duration(seconds: 90)))],
      );
      expect(v.verdict, UnlockVerdict.confirmed);
    });

    test('a finished trip with this bike, started after the send minus 2 min, confirms', () {
      final done = finished(20254, sent.add(const Duration(seconds: 20)));
      final v = judgeUnlock(
        attempt: attempt,
        readAt: sent.add(const Duration(minutes: 5)),
        ongoing: const [],
        finished: [done],
      );
      expect(v.verdict, UnlockVerdict.confirmed);
      expect(v.tripId, 'done-20254');
      expect(v.rideOngoing, isFalse);
      expect(v.finishedTrip, done);
    });

    test('an older trip with the same bike does not confirm', () {
      final v = judgeUnlock(
        attempt: attempt,
        readAt: sent.add(const Duration(minutes: 3)),
        ongoing: const [],
        finished: [finished(20254, sent.subtract(const Duration(minutes: 10)))],
      );
      expect(v.verdict, UnlockVerdict.refuted);
    });

    test('another bike does not confirm', () {
      final v = judgeUnlock(
        attempt: attempt,
        readAt: sent.add(const Duration(seconds: 30)),
        ongoing: [ongoing(11111, sent.add(const Duration(seconds: 10)))],
      );
      expect(v.verdict, UnlockVerdict.pending);
    });

    test('nothing before 2 min stays pending', () {
      final v = judgeUnlock(
        attempt: attempt,
        readAt: sent.add(const Duration(seconds: 119)),
        ongoing: const [],
        finished: const [],
      );
      expect(v.verdict, UnlockVerdict.pending);
    });

    test('nothing at a read started 2 min after the send refutes', () {
      final v = judgeUnlock(
        attempt: attempt,
        readAt: sent.add(const Duration(seconds: 120)),
        ongoing: const [],
        finished: const [],
      );
      expect(v.verdict, UnlockVerdict.refuted);
    });

    test('without the finished trips read, never refutes', () {
      final v = judgeUnlock(
        attempt: attempt,
        readAt: sent.add(const Duration(minutes: 10)),
        ongoing: const [],
      );
      expect(v.verdict, UnlockVerdict.pending);
    });
  });

  group('after the dock answered OK', () {
    final sent = DateTime.utc(2026, 12, 12, 9);
    final answered = sent.add(const Duration(seconds: 3));
    UnlockAttempt attemptAnsweredAt(DateTime? at) => UnlockAttempt(
      sentAt: sent,
      stationNumber: 1,
      standNumber: 6,
      bikeNumber: 20254,
      releasedAt: at,
    );
    UnlockVerdict verdictAt(UnlockAttempt a, DateTime readAt) =>
        judgeUnlock(attempt: a, readAt: readAt, ongoing: const [], finished: const []).verdict;

    test('no trip 95 s after the answer refutes: 60 s to press, 20 s to pull, '
        'the trip shows about 10 s later', () {
      final a = attemptAnsweredAt(answered);
      expect(releasedRefuteAfter, const Duration(seconds: 95));
      expect(a.refuteAt, answered.add(const Duration(seconds: 95)));
      expect(verdictAt(a, answered.add(const Duration(seconds: 94))), UnlockVerdict.pending);
      expect(verdictAt(a, answered.add(const Duration(seconds: 95))), UnlockVerdict.refuted);
    });

    test('a slow answer moves the verdict past 2 min after the send', () {
      final slow = attemptAnsweredAt(sent.add(const Duration(seconds: 28)));
      expect(slow.refuteAt, sent.add(const Duration(seconds: 123)));
      expect(verdictAt(slow, sent.add(const Duration(seconds: 120))), UnlockVerdict.pending);
    });

    test('without an answer, the verdict waits 2 min after the send', () {
      expect(attemptAnsweredAt(null).refuteAt, sent.add(unlockRefuteAfter));
    });

    test('the schedule reads at the refutation instant', () {
      var v = UnlockVerifier(attemptAnsweredAt(answered));
      for (final s in [2, 5, 10, 15, 20, 30, 40, 50, 60, 70]) {
        expect(v.nextReadAt, sent.add(Duration(seconds: s)));
        v = v.read(at: v.nextReadAt, ongoing: const [], finished: const []);
        expect(v.verdict, UnlockVerdict.pending);
      }
      expect(v.nextReadAt, answered.add(const Duration(seconds: 95)));
      v = v.read(at: v.nextReadAt, ongoing: const [], finished: const []);
      expect(v.verdict, UnlockVerdict.refuted);
    });
  });

  group('UnlockVerifier', () {
    final sent = DateTime.utc(2026, 12, 12, 9);
    final attempt = UnlockAttempt(
      sentAt: sent,
      stationNumber: 1,
      standNumber: 6,
      bikeNumber: 20254,
    );

    test('walks the schedule, then settles', () {
      var v = UnlockVerifier(attempt);
      expect(v.nextReadAt, sent.add(const Duration(seconds: 2)));
      v = v.read(at: sent.add(const Duration(seconds: 2)), ongoing: const []);
      expect(v.verdict, UnlockVerdict.pending);
      expect(v.reads, 1);
      expect(v.nextReadAt, sent.add(const Duration(seconds: 5)));
      v = v.readFailed(sent.add(const Duration(seconds: 5)));
      expect(v.failedReads, 1);
      expect(v.nextReadAt, sent.add(const Duration(seconds: 10)));
      v = v.read(at: sent.add(const Duration(seconds: 120)), ongoing: const [], finished: const []);
      expect(v.verdict, UnlockVerdict.refuted);
      expect(v.settled, isTrue);
    });

    test('a verifier resumed after a restart reads at once', () {
      final restarted = UnlockVerifier(attempt);
      expect(restarted.nextReadAt.isBefore(sent.add(const Duration(minutes: 30))), isTrue);
    });

    test('a confirmation keeps the trip id', () {
      final v = UnlockVerifier(attempt).read(
        at: sent.add(const Duration(seconds: 20)),
        ongoing: [
          OngoingTrip(id: 't', bikeNumber: 20254, startedAt: sent.add(const Duration(seconds: 15))),
        ],
      );
      expect(v.verdict, UnlockVerdict.confirmed);
      expect(v.tripId, 't');
      expect(v.rideOngoing, isTrue);
    });
  });

  test('the dock windows of docs/api.md §6.1 step 8', () {
    expect(dockButtonWindow, const Duration(seconds: 60));
    expect(dockPullWindow, const Duration(seconds: 20));
  });

  group('pickBike', () {
    final good = bike(1, rating: 95, ratingCount: 30);
    final fair = bike(2, rating: 70, ratingCount: 10);
    final electric = bike(3, type: BikeType.electrical, battery: 90, rating: 80, ratingCount: 5);
    final reserved = bike(4, reserved: true, rating: 100, ratingCount: 30);
    final broken = bike(5, status: BikeStatus.maintenance, rating: 100, ratingCount: 30);

    test('the best free bike, whatever its kind', () {
      expect(pickBike([fair, reserved, broken, good])?.number, 1);
    });

    test('the best of the kind asked', () {
      expect(pickBike([good, fair, electric], kind: BikeChoice.electric)?.number, 3);
      expect(pickBike([electric, fair], kind: BikeChoice.mechanical)?.number, 2);
    });

    test('a kind missing: the best of any kind rather than nothing', () {
      expect(pickBike([fair, good], kind: BikeChoice.electric)?.number, 1);
    });

    test('bikes already chosen for the group are left for others', () {
      expect(pickBike([good, fair], skip: {1})?.number, 2);
      expect(pickBike([good], skip: {1}), isNull);
    });

    test('a bike without a stand cannot be released', () {
      expect(pickBike([bike(6, stand: null)]), isNull);
    });
  });

  group('preselectedKind', () {
    test('a kind asked on the way in (the planner) wins over the preference', () {
      expect(
        preselectedKind(BikeChoice.mechanical, preferred: BikeChoice.electric),
        BikeChoice.mechanical,
      );
    });

    test('nothing asked: the kind preferred in Préférences', () {
      expect(preselectedKind(BikeChoice.any, preferred: BikeChoice.electric), BikeChoice.electric);
      expect(preselectedKind(BikeChoice.any, preferred: BikeChoice.any), BikeChoice.any);
    });
  });

  group('next unlock of the account', () {
    final sent = DateTime.utc(2026, 12, 13, 10);

    test('the server refuses a second release for about 60 s', () {
      expect(nextUnlockAt(sent), sent.add(const Duration(seconds: 62)));
      expect(nextUnlockAt(null), isNull);
    });
  });
}
