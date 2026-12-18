/// Unlocking a bike: what must hold before the request leaves, and how an
/// uncertain answer is settled by reading the trips back (docs/api.md §4.4,
/// §6.1).
library;

import 'package:collection/collection.dart';

import '../core/geo.dart';
import '../data/account/models/booking.dart';
import '../data/account/models/common.dart';
import '../data/account/models/subscription.dart';
import '../data/account/models/trip.dart';
import '../data/stations/bike.dart';
import '../data/stations/station.dart';
import 'planner.dart';

/// Why an unlock cannot be sent now.
enum UnlockBlock {
  signedOut,

  /// No current, unlocked subscription or ticket (docs/api.md §6.1 step 3).
  noSubscription,

  /// The station is closed, offline or not renting.
  stationCannotRent,

  /// The bike is not (or no longer) docked at this station.
  bikeGone,

  /// Docked, but not `AVAILABLE` (rented, in maintenance...).
  bikeUnavailable,

  /// Booked by another account (docs/api.md §6.1 step 5, §7.2).
  bikeReserved,

  /// The position is known and farther than `bike.release.distance`.
  tooFar,

  /// An earlier unlock of this account awaits its verification: a second
  /// send could release a second bike (docs/api.md §4.4).
  pending,
}

/// Facts the user should know before sliding, which do not prevent it.
enum UnlockWarning {
  /// No fix, or a fix older than [positionMaxAge]. The request carries no
  /// position and the server-side check is not measured at Toulouse
  /// (docs/api.md §6.1 step 2, §10.1 point 6), so the app does not block.
  positionUnknown,

  /// Beyond the release distance, but within the fix accuracy.
  positionImprecise,

  /// A trip is already ongoing: the server may answer
  /// `trips.exception.invalid.customer.maxBikesRented`.
  rideOngoing,

  /// The account booked another bike: the server may refuse this one
  /// (docs/api.md §6.2, `trips.exception.bookings.already.reserved`).
  otherBooking,
}

/// A fix older than this is treated as unknown.
const positionMaxAge = Duration(minutes: 2);

/// What [assessUnlock] found.
final class UnlockAssessment {
  const UnlockAssessment({
    required this.blocks,
    required this.warnings,
    required this.limit,
    required this.distanceChecked,
    this.metres,
    this.accuracy,
    this.bookedByMe = false,
  });

  final List<UnlockBlock> blocks;
  final List<UnlockWarning> warnings;

  /// Straight-line distance from a fresh fix to the station.
  final double? metres;

  /// Accuracy of that fix, metres.
  final double? accuracy;

  /// `bike.release.distance`, metres.
  final int limit;

  /// False when the contract disables the check
  /// (`geolocation.check.disabled`).
  final bool distanceChecked;

  /// The bike is the one this account booked.
  final bool bookedByMe;

  bool get canSend => blocks.isEmpty;
}

/// The rules the official app applies before an unlock (docs/api.md §6.1),
/// plus Biclou's guard against a second send while a first one is
/// unsettled (§4.4).
///
/// [subscriptions] are the usable ones; [booking] is the account's booking,
/// if any; [location] the last fix.
UnlockAssessment assessUnlock({
  required bool signedIn,
  required List<Subscription> subscriptions,
  required Station? station,
  required Bike? bike,
  required Booking? booking,
  required UserLocation? location,
  required int releaseDistance,
  required bool geolocationCheckDisabled,
  required bool rideOngoing,
  required bool unlockPending,
  required DateTime now,
}) {
  final blocks = <UnlockBlock>[];
  final warnings = <UnlockWarning>[];
  if (!signedIn) blocks.add(UnlockBlock.signedOut);
  if (unlockPending) blocks.add(UnlockBlock.pending);
  if (signedIn && subscriptions.isEmpty) blocks.add(UnlockBlock.noSubscription);
  if (station == null || !station.canRent) blocks.add(UnlockBlock.stationCannotRent);

  final activeBooking = booking != null && isBookingActive(booking, now) ? booking : null;
  final bookedByMe =
      bike != null && activeBooking != null && sameUuid(activeBooking.bikeId, bike.id);
  if (bike == null || station == null || bike.stationNumber != station.number) {
    blocks.add(UnlockBlock.bikeGone);
  } else if (bike.status != BikeStatus.available) {
    blocks.add(UnlockBlock.bikeUnavailable);
  } else if (bike.isReserved && !bookedByMe) {
    blocks.add(UnlockBlock.bikeReserved);
  }
  if (activeBooking != null && !bookedByMe) warnings.add(UnlockWarning.otherBooking);
  if (rideOngoing) warnings.add(UnlockWarning.rideOngoing);

  final fresh = location != null && now.difference(location.at) < positionMaxAge ? location : null;
  final metres = fresh == null || station == null
      ? null
      : metresBetween(fresh.position, station.position);
  if (!geolocationCheckDisabled) {
    if (metres == null) {
      warnings.add(UnlockWarning.positionUnknown);
    } else if (metres - fresh!.accuracy > releaseDistance) {
      blocks.add(UnlockBlock.tooFar);
    } else if (metres > releaseDistance) {
      warnings.add(UnlockWarning.positionImprecise);
    }
  }
  return UnlockAssessment(
    blocks: blocks,
    warnings: warnings,
    metres: metres,
    accuracy: fresh?.accuracy,
    limit: releaseDistance,
    distanceChecked: !geolocationCheckDisabled,
    bookedByMe: bookedByMe,
  );
}

/// The bike to preselect: the best free one (by [Bike.score]) of [kind],
/// else the best of any kind; never one in [skip] (bikes already chosen
/// for the group) nor one without a stand.
Bike? pickBike(Iterable<Bike> bikes, {BikeChoice kind = BikeChoice.any, Set<int> skip = const {}}) {
  final free = bikes
      .where((b) => b.isFree && b.standNumber != null && !skip.contains(b.number))
      .sorted((a, b) => b.score.compareTo(a.score));
  bool fits(Bike b) => switch (kind) {
    BikeChoice.any => true,
    BikeChoice.electric => b.isElectric,
    BikeChoice.mechanical => !b.isElectric,
  };
  return free.firstWhereOrNull(fits) ?? free.firstOrNull;
}

/// The kind [pickBike] looks for: the one asked on the way in (the
/// planner's choice), else the one [preferred] in Préférences.
BikeChoice preselectedKind(BikeChoice asked, {required BikeChoice preferred}) =>
    asked == BikeChoice.any ? preferred : asked;

/// After any `POST .../trips`, another release of the same account is
/// refused (`trips.exception.release.already.requested`) for about 60 s:
/// last refusal at 59.5 s, accepted at 61 s (docs/api.md §6.1 step 9).
/// Two seconds of margin.
const releaseLock = Duration(seconds: 62);

/// When the account may send its next unlock, after one sent at
/// [lastSentAt]; null when none was sent.
DateTime? nextUnlockAt(DateTime? lastSentAt) => lastSentAt?.add(releaseLock);

/// A booking is running: before its end, or with an end the API did not
/// give (its format was never captured, docs/api.md §6.2).
bool isBookingActive(Booking b, DateTime now) => b.endTime == null || now.isBefore(b.endTime!);

/// UUIDs compare without case (docs/api.md §2.3: the API accepts both).
bool sameUuid(String? a, String? b) => a != null && b != null && a.toLowerCase() == b.toLowerCase();

/// The subscription preselected when several can unlock: a yearly one
/// (`LT`) first, then the one whose current period ends last. The user can
/// switch (docs/api.md §6.1 step 3: the official app asks).
Subscription? defaultSubscription(List<Subscription> subscriptions, DateTime now) {
  if (subscriptions.isEmpty) return null;
  int rank(Subscription s) => s.type == PlanType.lt ? 0 : 1;
  DateTime end(Subscription s) {
    final p = s.periodAt(now) ?? s.lastPeriod;
    return p?.validityEnd ?? DateTime.utc(9999);
  }

  return subscriptions.sorted((a, b) {
    final r = rank(a).compareTo(rank(b));
    return r != 0 ? r : end(b).compareTo(end(a));
  }).first;
}

// ---------------------------------------------------------------------------
// The dock (docs/api.md §6.1 step 8, CGAU 5.3)

/// After `transactionState: OK`, the user presses the dock's button within
/// this window; the dock beeps twice.
const dockButtonWindow = Duration(seconds: 60);

/// Then the bike must leave the dock within this window, or it relocks.
const dockPullWindow = Duration(seconds: 20);

// ---------------------------------------------------------------------------
// Verification (docs/api.md §4.4, §6.1 step 10)

/// What was sent, kept to recognise the trip it creates.
final class UnlockAttempt {
  const UnlockAttempt({
    required this.sentAt,
    required this.stationNumber,
    required this.standNumber,
    required this.bikeNumber,
    this.releasedAt,
  });

  /// When the request left, device clock.
  final DateTime sentAt;
  final int stationNumber;
  final int? standNumber;
  final int bikeNumber;

  /// When the dock answered `OK`, device clock; null while unknown (no
  /// answer, an uncertain one, or a record saved before it was kept).
  final DateTime? releasedAt;

  /// The read instant from which no trip refutes the unlock:
  /// [releasedRefuteAfter] after the dock opened when that time is known,
  /// else [unlockRefuteAfter] after the send.
  DateTime get refuteAt => releasedAt?.add(releasedRefuteAfter) ?? sentAt.add(unlockRefuteAfter);
}

enum UnlockVerdict {
  /// Not known yet: read again at [UnlockVerifier.nextReadAt].
  pending,

  /// A trip with this bike started: the bike was released.
  confirmed,

  /// No trip by [UnlockAttempt.refuteAt]: not released, nothing is billed.
  refuted,
}

/// Cumulated read instants after the send, from velov-plus (docs/api.md
/// §6.1 step 10).
const unlockReadSchedule = [
  Duration(seconds: 2),
  Duration(seconds: 5),
  Duration(seconds: 10),
  Duration(seconds: 15),
  Duration(seconds: 20),
  Duration(seconds: 30),
  Duration(seconds: 40),
  Duration(seconds: 50),
  Duration(seconds: 60),
  Duration(seconds: 70),
  Duration(seconds: 120),
];

/// Past the schedule (reads failed, app resumed late), read at this pace.
const unlockLateReadInterval = Duration(seconds: 30);

/// No trip at a read started this long after the send refutes an unlock
/// whose dock answer is unknown: the dock may have opened as late as the
/// request's 30 s timeout (docs/api.md §6.1 step 10).
const unlockRefuteAfter = Duration(minutes: 2);

/// No trip at a read started this long after the dock answered `OK`
/// refutes the unlock: 60 s to press the button, 20 s to pull the bike
/// (CGAU 5.3), the trip shows about 10 s after the bike leaves (DC §5.6),
/// and 5 s of margin (docs/api.md §6.1 steps 8 and 10). The server takes
/// another unlock from about 61 s after the send (step 9).
const releasedRefuteAfter = Duration(seconds: 95);

/// A trip started this long before the send still counts: the device and
/// server clocks differ (velov-plus iOS uses 2 min, web 5 min; the shorter
/// one is kept, it confirms less wrongly).
const unlockStartTolerance = Duration(minutes: 2);

/// When the read after [lastReadAt] is due. With no read yet, the first
/// instant of the schedule; a time in the past means "now". [refuteAt], when
/// given, is read too: a verdict is reached as soon as it can be.
DateTime nextUnlockRead({required DateTime sentAt, DateTime? lastReadAt, DateTime? refuteAt}) {
  final instants = [for (final offset in unlockReadSchedule) sentAt.add(offset), ?refuteAt]..sort();
  for (final t in instants) {
    if (lastReadAt == null || t.isAfter(lastReadAt)) return t;
  }
  return lastReadAt!.add(unlockLateReadInterval);
}

/// The outcome of one read.
final class UnlockJudgement {
  const UnlockJudgement(this.verdict, {this.tripId, this.rideOngoing = false, this.finishedTrip});

  final UnlockVerdict verdict;
  final String? tripId;

  /// The confirming trip is still running.
  final bool rideOngoing;

  /// The finished trip that confirmed the unlock, when the ride already
  /// ended before a read saw it in `trips/ongoing`.
  final Trip? finishedTrip;
}

/// Judges [attempt] from fresh reads of `trips/ongoing` and, when they were
/// read, the finished trips (newest first). [readAt] is when the reads
/// started: what they show is at least that recent.
///
/// Confirmed by an ongoing trip with this bike, or a finished one started
/// after the send minus [unlockStartTolerance]. Refuted only when both
/// lists were read at or after [UnlockAttempt.refuteAt] and show no such
/// trip (docs/api.md §6.1 step 10).
UnlockJudgement judgeUnlock({
  required UnlockAttempt attempt,
  required DateTime readAt,
  required List<OngoingTrip> ongoing,
  List<Trip>? finished,
}) {
  final earliest = attempt.sentAt.subtract(unlockStartTolerance);
  bool recent(DateTime? start) => start != null && !start.isBefore(earliest);

  for (final t in ongoing) {
    if (t.bikeNumber == attempt.bikeNumber && (t.startedAt == null || recent(t.startedAt))) {
      return UnlockJudgement(UnlockVerdict.confirmed, tripId: t.id, rideOngoing: true);
    }
  }
  if (finished != null) {
    for (final t in finished) {
      if (t.bikeNumber == attempt.bikeNumber && recent(t.startedAt)) {
        return UnlockJudgement(UnlockVerdict.confirmed, tripId: t.id, finishedTrip: t);
      }
    }
    if (!readAt.isBefore(attempt.refuteAt)) {
      return const UnlockJudgement(UnlockVerdict.refuted);
    }
  }
  return const UnlockJudgement(UnlockVerdict.pending);
}

/// Whether [ongoing] alone already confirms [attempt], in which case the
/// finished trips need not be read.
bool ongoingConfirms(UnlockAttempt attempt, List<OngoingTrip> ongoing, DateTime readAt) =>
    judgeUnlock(attempt: attempt, readAt: readAt, ongoing: ongoing).verdict ==
    UnlockVerdict.confirmed;

/// The verification of one unlock, as an immutable state machine driven by
/// the caller's clock: ask [nextReadAt], read, feed [read] or [readFailed].
/// Never sends anything.
final class UnlockVerifier {
  const UnlockVerifier(
    this.attempt, {
    this.lastReadAt,
    this.reads = 0,
    this.failedReads = 0,
    this.verdict = UnlockVerdict.pending,
    this.tripId,
    this.rideOngoing = false,
    this.finishedTrip,
  });

  final UnlockAttempt attempt;
  final DateTime? lastReadAt;

  /// Successful reads.
  final int reads;
  final int failedReads;
  final UnlockVerdict verdict;
  final String? tripId;
  final bool rideOngoing;
  final Trip? finishedTrip;

  bool get settled => verdict != UnlockVerdict.pending;

  DateTime get nextReadAt =>
      nextUnlockRead(sentAt: attempt.sentAt, lastReadAt: lastReadAt, refuteAt: attempt.refuteAt);

  UnlockVerifier read({
    required DateTime at,
    required List<OngoingTrip> ongoing,
    List<Trip>? finished,
  }) {
    final j = judgeUnlock(attempt: attempt, readAt: at, ongoing: ongoing, finished: finished);
    return UnlockVerifier(
      attempt,
      lastReadAt: at,
      reads: reads + 1,
      failedReads: failedReads,
      verdict: j.verdict,
      tripId: j.tripId,
      rideOngoing: j.rideOngoing,
      finishedTrip: j.finishedTrip,
    );
  }

  UnlockVerifier readFailed(DateTime at) =>
      UnlockVerifier(attempt, lastReadAt: at, reads: reads, failedReads: failedReads + 1);
}
