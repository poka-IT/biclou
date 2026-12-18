import 'package:biclou/core/ride_alerts.dart';
import 'package:biclou/data/account/models/trip.dart';
import 'package:biclou/domain/ride.dart';
import 'package:biclou/domain/ride_alerts.dart';
import 'package:biclou/domain/ride_pending.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/builders.dart';

void main() {
  final now = DateTime.utc(2026, 12, 13, 9);
  String? names(int n) => {1: 'Capitole', 2: 'Jean Jaurès'}[n];
  OngoingTrip riding(String id, {int minutesAgo = 7, int? bike = 101, int? from = 1}) =>
      OngoingTrip(
        id: id,
        bikeNumber: bike,
        startStation: from,
        startedAt: now.subtract(Duration(minutes: minutesAgo)),
      );

  group('poll pace of trips/ongoing', () {
    test('in front: 5 s riding, 60 s idle', () {
      expect(
        ongoingPollPeriod([riding('a')], foreground: true, now: now),
        const Duration(seconds: 5),
      );
      expect(ongoingPollPeriod(const [], foreground: true, now: now), idlePollPeriod);
    });

    test('in the background: 10 s riding, 5 min idle', () {
      expect(
        ongoingPollPeriod([riding('a')], foreground: false, now: now),
        const Duration(seconds: 10),
      );
      expect(ongoingPollPeriod(const [], foreground: false, now: now), const Duration(minutes: 5));
    });

    test('in the background past the follow-up limit: idle pace', () {
      final old = riding('a', minutesAgo: 181);
      expect(ongoingPollPeriod([old], foreground: false, now: now), idleBackgroundPollPeriod);
      expect(ongoingPollPeriod([old], foreground: true, now: now), ridePollPeriod);
    });

    test('leaves the rate limit of the API client (40 requests per 10 s) nearly whole', () {
      for (final p in [ridePollPeriod, rideBackgroundPollPeriod, failedPollPeriod]) {
        expect(p, greaterThanOrEqualTo(const Duration(seconds: 5)), reason: '2 reads per 10 s');
      }
    });
  });

  group('processor kept awake during a ride', () {
    test('out of the front: until 1 h after the start', () {
      expect(rideWakeLimit, const Duration(hours: 1));
      expect(
        rideWakeUntil([riding('a')], foreground: false, now: now),
        now.subtract(const Duration(minutes: 7)).add(rideWakeLimit),
      );
    });

    test('in front: never, the screen keeps it awake', () {
      expect(rideWakeUntil([riding('a')], foreground: true, now: now), isNull);
    });

    test('from the limit on: no more', () {
      expect(rideWakeUntil([riding('a', minutesAgo: 59)], foreground: false, now: now), isNotNull);
      expect(rideWakeUntil([riding('a', minutesAgo: 60)], foreground: false, now: now), isNull);
    });

    test("a friend's bike taken later: from its start", () {
      expect(
        rideWakeUntil(
          [riding('a', minutesAgo: 70), riding('b', minutesAgo: 10)],
          foreground: false,
          now: now,
        ),
        now.subtract(const Duration(minutes: 10)).add(rideWakeLimit),
      );
    });

    test('no ride, or no start time: never', () {
      expect(rideWakeUntil(const [], foreground: false, now: now), isNull);
      expect(rideWakeUntil(const [OngoingTrip(id: 'a')], foreground: false, now: now), isNull);
    });

    test('during an unlock out of the front: kept awake until refuteAt + margin, capped at 3 min', () {
      final released = PendingWrite(
        kind: PendingWriteKind.unlock,
        contract: 'toulouse',
        accountId: 'a',
        sentAt: now,
        stationNumber: 59,
        standNumber: 6,
        bikeNumber: 20254,
        released: true,
        releasedAt: now.add(const Duration(seconds: 2)),
      );
      final until = unlockWakeUntil(released);
      expect(until, now.add(const Duration(seconds: 2)).add(const Duration(seconds: 95)).add(unlockWakeMargin));
      expect(
        rideWakeUntil(const [], foreground: false, now: now, unlockUntil: until),
        until,
      );
      expect(rideWakeUntil(const [], foreground: true, now: now, unlockUntil: until), isNull);
      expect(rideWakeUntil(const [], foreground: false, now: until, unlockUntil: until), isNull);

      final slow = PendingWrite(
        kind: PendingWriteKind.unlock,
        contract: 'toulouse',
        accountId: 'a',
        sentAt: now,
        stationNumber: 59,
        bikeNumber: 20254,
        released: true,
        releasedAt: now.add(const Duration(minutes: 2)),
      );
      expect(unlockWakeUntil(slow), now.add(unlockWakeLimit));
    });

    test('both riding and unlocking: takes the later wake deadline', () {
      final unlockUntil = now.add(const Duration(seconds: 100));
      expect(
        rideWakeUntil([riding('a', minutesAgo: 59)], foreground: false, now: now, unlockUntil: unlockUntil),
        unlockUntil,
      );
      expect(
        rideWakeUntil([riding('a', minutesAgo: 5)], foreground: false, now: now, unlockUntil: unlockUntil),
        now.subtract(const Duration(minutes: 5)).add(rideWakeLimit),
      );
    });
  });

  group('follow-up limit', () {
    test('3 h after the latest start', () {
      expect(rideWatchLimit, const Duration(hours: 3));
      expect(rideWatchExpired([riding('a', minutesAgo: 179)], now), isFalse);
      expect(rideWatchExpired([riding('a', minutesAgo: 180)], now), isTrue);
      expect(
        rideWatchExpired([riding('a', minutesAgo: 200), riding('b', minutesAgo: 10)], now),
        isFalse,
        reason: 'a friend took a bike later: the group still rides',
      );
    });

    test('no trip, or no start time: never', () {
      expect(rideWatchExpired(const [], now), isFalse);
      expect(rideWatchExpired(const [OngoingTrip(id: 'a')], now), isFalse);
    });
  });

  group('diffRides', () {
    test('a new trip starts, a followed one ends', () {
      final a = riding('a');
      final b = riding('b');
      final change = diffRides([a], [b]);
      expect(change.started.map((t) => t.id), ['b']);
      expect(change.ended.map((t) => t.id), ['a']);
      expect(change.isEmpty, isFalse);
    });

    test('the same trips: nothing changes, even when a field moves', () {
      final a = riding('a');
      final change = diffRides([a], [riding('a', bike: 202)]);
      expect(change.isEmpty, isTrue);
    });

    test('the ended trip keeps what was last read of it', () {
      final a = riding('a', bike: 303);
      expect(diffRides([a], const []).ended.single.bikeNumber, 303);
    });
  });

  group('ridingAlert', () {
    test('the latest started trip, its bike and its departure station', () {
      final alert = ridingAlert([riding('a')], names: names, now: now)!;
      expect(alert.tripId, 'a');
      expect(alert.bikeNumber, 101);
      expect(alert.startStation, 'Capitole');
      expect(alert.startedAt, now.subtract(const Duration(minutes: 7)));
      expect(alert.bikes, 1);
    });

    test('a group: the latest start, and how many bikes', () {
      final alert = ridingAlert(
        [riding('old', minutesAgo: 9, from: 2), riding('new', minutesAgo: 3)],
        names: names,
        now: now,
      )!;
      expect(alert.tripId, 'new');
      expect(alert.bikes, 2);
    });

    test('unknown station name: none, rather than a number', () {
      expect(ridingAlert([riding('a', from: 99)], names: names, now: now)!.startStation, isNull);
    });

    test('nothing to show: no trip, no start time, or past the limit', () {
      expect(ridingAlert(const [], names: names, now: now), isNull);
      expect(
        ridingAlert(
          const [OngoingTrip(id: 'a')],
          names: names,
          now: now,
        ),
        isNull,
      );
      expect(ridingAlert([riding('a', minutesAgo: 181)], names: names, now: now), isNull);
    });
  });

  group('dockedAlert', () {
    test('seen leaving trips/ongoing: an estimated duration, rounded up', () {
      final trip = riding('a');
      final seen = now.add(const Duration(seconds: 5));
      final alert = dockedAlertSeen(EndedRide(trip, seenAt: seen));
      expect(alert.tripId, 'a');
      expect(alert.minutes, 8, reason: '7 min 5 s, rounded up like the API');
      expect(alert.estimated, isTrue);
      expect(alert.station, isNull, reason: 'the arrival is only in the history');
    });

    test('a ride of a few seconds counts 1 min', () {
      final trip = OngoingTrip(id: 'a', startedAt: now);
      expect(dockedAlertSeen(EndedRide(trip, seenAt: now)).minutes, 1);
    });

    test('no start time: no duration', () {
      expect(dockedAlertSeen(EndedRide(const OngoingTrip(id: 'a'), seenAt: now)).minutes, isNull);
    });

    test('from the history: exact duration, station, stand and time', () {
      final ended = now.add(const Duration(minutes: 12));
      final trip = Trip(
        id: 'a',
        status: TripStatus.finished,
        startedAt: now,
        endedAt: ended,
        endStation: 2,
        endStand: 4,
        durationMinutes: 12,
      );
      final alert = dockedAlertFromHistory(trip, names: names);
      expect(
        alert,
        DockedAlert(tripId: 'a', minutes: 12, station: 'Jean Jaurès', stand: 4, endedAt: ended),
      );
      expect(alert.estimated, isFalse);
    });

    test('the name of the sale wins over the catalogue', () {
      const trip = Trip(id: 'a', endStation: 2, endStationName: 'JEAN JAURES (billed)');
      expect(dockedAlertFromHistory(trip, names: names).station, 'JEAN JAURES (billed)');
    });
  });

  group('rideMinutes', () {
    test('the API duration first', () {
      final trip = Trip(
        id: 'a',
        durationMinutes: 12,
        startedAt: now,
        endedAt: now.add(const Duration(minutes: 30)),
      );
      expect(rideMinutes(trip: trip), (minutes: 12, estimated: false));
    });

    test('else from the start and end times of the history', () {
      final trip = Trip(
        id: 'a',
        startedAt: now,
        endedAt: now.add(const Duration(minutes: 4, seconds: 1)),
      );
      expect(rideMinutes(trip: trip), (minutes: 5, estimated: false));
    });

    test('else estimated from the read that saw the end', () {
      final seen = EndedRide(riding('a'), seenAt: now);
      expect(
        rideMinutes(
          trip: const Trip(id: 'a'),
          seen: seen,
        ),
        (minutes: 7, estimated: true),
      );
      expect(rideMinutes(seen: seen), (minutes: 7, estimated: true));
    });

    test('unknown', () {
      expect(rideMinutes(), (minutes: null, estimated: false));
    });
  });

  group('the route of an ended ride', () {
    final a = station(1, at: capitole);
    final b = station(2, at: north(capitole, 900));

    test('two stations: the leg to route between them', () {
      final route = endedRoute(const Trip(id: 't', startStation: 1, endStation: 2), [a, b]);
      expect(route.from, a);
      expect(route.to, b);
      expect(route.sameStation, isFalse);
      expect(route.canRoute, isTrue);
    });

    test('back to the departure station: nothing to route', () {
      final route = endedRoute(const Trip(id: 't', startStation: 1, endStation: 1), [a, b]);
      expect(route.sameStation, isTrue);
      expect(route.canRoute, isFalse);
    });

    test('a station missing from the catalogue, or stripped from the trip', () {
      expect(
        endedRoute(const Trip(id: 't', startStation: 1, endStation: 9), [a, b]).canRoute,
        isFalse,
      );
      expect(endedRoute(const Trip(id: 't'), [a, b]).from, isNull);
    });
  });

  test('the end screen opens by itself within 15 min of the end', () {
    final seen = EndedRide(riding('a'), seenAt: now);
    expect(opensEndScreen(seen, now.add(const Duration(minutes: 14))), isTrue);
    expect(opensEndScreen(seen, now.add(const Duration(minutes: 15))), isFalse);
  });

  test('a ride still open at the limit', () {
    final alert = stillRidingAlert([riding('a', minutesAgo: 190, bike: 7)]);
    expect(alert, const StillRidingAlert(tripId: 'a', after: Duration(hours: 3), bikeNumber: 7));
  });

  group('unlockingAlert', () {
    test('mirrors a released or verifying unlock write', () {
      final released = PendingWrite(
        kind: PendingWriteKind.unlock,
        contract: 'toulouse',
        accountId: 'a',
        sentAt: now,
        stationNumber: 59,
        standNumber: 6,
        bikeNumber: 20254,
        released: true,
      );
      expect(
        unlockingAlert(released),
        UnlockingAlert(
          tripId: released.id,
          stationNumber: 59,
          bikeNumber: 20254,
          standNumber: 6,
          released: true,
        ),
      );
      final verifying = PendingWrite(
        kind: PendingWriteKind.unlock,
        contract: 'toulouse',
        accountId: 'a',
        sentAt: now,
        stationNumber: 59,
        bikeNumber: 20254,
      );
      expect(unlockingAlert(verifying)!.released, isFalse);
      expect(unlockingAlert(null), isNull);
    });
  });

  test('recentFinishedTrip: within the end-screen window only', () {
    expect(recentFinishedTrip(Trip(id: 'a', endedAt: now.subtract(const Duration(minutes: 14))), now), isTrue);
    expect(recentFinishedTrip(Trip(id: 'a', endedAt: now.subtract(const Duration(minutes: 15))), now), isFalse);
    expect(recentFinishedTrip(const Trip(id: 'a'), now), isFalse);
  });
}
