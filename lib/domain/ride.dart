/// The ride around the unlock: booking a bike, following the trip, its end,
/// and the rating invitation (docs/api.md §6.2 to §6.4).
library;

import 'package:collection/collection.dart';
import 'package:latlong2/latlong.dart';

import '../core/geo.dart';
import '../data/account/models/booking.dart';
import '../data/account/models/subscription.dart';
import '../data/account/models/trip.dart';
import '../data/stations/bike.dart';
import '../data/stations/station.dart';
import 'planner.dart';
import 'unlock.dart';

// ---------------------------------------------------------------------------
// The ride in progress (docs/api.md §6.3)

/// Poll pace of `trips/ongoing` during a ride, in front: the docked bike is
/// seen 2.5 s after the server closes the trip, on average. The official
/// app reads every 5 to 10 s, velov-plus every 20 s (docs/api.md §6.3).
const ridePollPeriod = Duration(seconds: 5);

/// Poll pace when no ride is known (a screen shows the ride banner).
const idlePollPeriod = Duration(seconds: 60);

/// Poll pace after a failed read.
const failedPollPeriod = Duration(seconds: 20);

/// The trip to show when the API lists several: the latest started.
OngoingTrip? currentTrip(List<OngoingTrip> trips) =>
    trips.sortedBy<DateTime>((t) => t.startedAt ?? DateTime.utc(0)).lastOrNull;

/// The trip [followedId] is no longer ongoing: the bike was docked.
bool rideEnded(String followedId, List<OngoingTrip> ongoing) =>
    !ongoing.any((t) => t.id == followedId);

/// How long the history may take to show a trip that left `ongoing`
/// (velov-plus, docs/api.md §6.3).
const rideEndHistoryWait = Duration(minutes: 2);

/// Pace of the history reads while waiting.
const rideEndHistoryRetry = Duration(seconds: 10);

/// Where the lookup of an ended trip stands.
final class EndedTripLookup {
  const EndedTripLookup({this.trip, this.givenUp = false, this.retryIn});

  final Trip? trip;

  /// Not in the history [rideEndHistoryWait] after the first look.
  final bool givenUp;

  /// When to read the history again; null once found or given up.
  final Duration? retryIn;
}

/// Finds [tripId] in [history]; while absent, read again every
/// [rideEndHistoryRetry] until [rideEndHistoryWait] after [since].
EndedTripLookup lookupEndedTrip({
  required String tripId,
  required List<Trip> history,
  required DateTime since,
  required DateTime now,
}) {
  final found = history.firstWhereOrNull((t) => t.id == tripId);
  if (found != null) return EndedTripLookup(trip: found);
  if (!now.isBefore(since.add(rideEndHistoryWait))) return const EndedTripLookup(givenUp: true);
  return const EndedTripLookup(retryIn: rideEndHistoryRetry);
}

// ---------------------------------------------------------------------------
// Rating (docs/api.md §6.4)

/// The trip may be rated: finished, `isRated: false`, ended less than
/// [TripRating.window] ago, with its bike number (sent as `bikeId`).
bool canRate(Trip t, DateTime now) {
  final end = t.endedAt;
  return t.status == TripStatus.finished &&
      t.isRated == false &&
      t.bikeNumber != null &&
      end != null &&
      now.isBefore(end.add(TripRating.window));
}

/// The trip to invite a rating for: the last trip of [history] (newest
/// first), when [canRate] and unless it is the [dismissed] one. No push
/// notification carries this invitation.
Trip? ratingInvitation(List<Trip> history, DateTime now, {String? dismissed}) {
  final last = history
      .sortedBy<DateTime>((t) => t.endedAt ?? t.startedAt ?? DateTime.utc(0))
      .lastOrNull;
  return last != null && last.id != dismissed && canRate(last, now) ? last : null;
}

// ---------------------------------------------------------------------------
// Booking (docs/api.md §6.2)

/// The contract declares bookings: `bike.booking.duration` present (8
/// contracts out of 21, docs/api.md §8.1). `Contract.bookingDuration`
/// defaults to 900 s, so it cannot tell.
bool contractOffersBooking(String? bookingDurationFeature) =>
    bookingDurationFeature != null && bookingDurationFeature.trim().isNotEmpty;

enum BookingBlock {
  signedOut,
  noSubscription,

  /// Points balance below the `BIKE_BOOKING` price.
  notEnoughPoints,

  /// One booking at a time.
  alreadyBooked,

  /// Not docked, not available, reserved, or without a stand.
  bikeNotFree,

  /// An earlier booking awaits its verification.
  pending,
}

final class BookingAssessment {
  const BookingAssessment({required this.offered, required this.blocks, this.cost, this.balance});

  /// The contract and the rewards programme offer bookings at all.
  final bool offered;
  final List<BookingBlock> blocks;

  /// Points a booking costs.
  final int? cost;
  final int? balance;

  bool get canBook => offered && blocks.isEmpty;
}

/// The official app's conditions to book (docs/api.md §6.2): the contract
/// declares `bike.booking.duration`, the `BIKE_BOOKING` rule is active
/// ([cost] non null) and the balance reaches it, a usable subscription, no
/// running booking, a free docked bike with a stand.
///
/// An unknown [balance] does not block: the server answers
/// `bookings.exception.not.authorized` when it is too low.
BookingAssessment assessBooking({
  required bool contractOffersBooking,
  required int? cost,
  required bool signedIn,
  required int? balance,
  required List<Subscription> subscriptions,
  required Booking? activeBooking,
  required Bike? bike,
  required int stationNumber,
  required bool bookingPending,
  required DateTime now,
}) {
  final offered = contractOffersBooking && cost != null;
  final blocks = <BookingBlock>[];
  if (!signedIn) {
    blocks.add(BookingBlock.signedOut);
  } else {
    if (bookingPending) blocks.add(BookingBlock.pending);
    if (subscriptions.isEmpty) blocks.add(BookingBlock.noSubscription);
    if (cost != null && balance != null && balance < cost) blocks.add(BookingBlock.notEnoughPoints);
    if (activeBooking != null && isBookingActive(activeBooking, now)) {
      blocks.add(BookingBlock.alreadyBooked);
    }
  }
  if (bike == null ||
      !bike.isFree ||
      bike.standNumber == null ||
      bike.stationNumber != stationNumber) {
    blocks.add(BookingBlock.bikeNotFree);
  }
  return BookingAssessment(offered: offered, blocks: blocks, cost: cost, balance: balance);
}

/// The booking of the account to show: the running one, if any.
Booking? runningBooking(List<Booking> bookings, DateTime now) =>
    bookings.firstWhereOrNull((b) => isBookingActive(b, now));

enum BookingVerdict { pending, confirmed, refuted }

final class BookingJudgement {
  const BookingJudgement(this.verdict, {this.booking});
  final BookingVerdict verdict;
  final Booking? booking;
}

/// A booking still absent at a read started this long after the send is
/// refuted. docs/api.md §4.4 says "absente après relecture" without a
/// delay; this margin is Biclou's choice.
const bookingRefuteAfter = Duration(seconds: 10);

const _bookingReadSchedule = [Duration(seconds: 2), Duration(seconds: 5), Duration(seconds: 10)];

/// Read instants after an uncertain booking: 2, 5 and 10 s, then every 30 s.
DateTime nextBookingRead({required DateTime sentAt, DateTime? lastReadAt}) {
  for (final offset in _bookingReadSchedule) {
    final t = sentAt.add(offset);
    if (lastReadAt == null || t.isAfter(lastReadAt)) return t;
  }
  return lastReadAt!.add(unlockLateReadInterval);
}

/// Settles an uncertain booking of the bike [bikeId] from `GET /bookings`.
BookingJudgement judgeBooking({
  required DateTime sentAt,
  required String? bikeId,
  required DateTime readAt,
  required List<Booking> bookings,
}) {
  final found = bookings.firstWhereOrNull((b) => sameUuid(b.bikeId, bikeId));
  if (found != null) return BookingJudgement(BookingVerdict.confirmed, booking: found);
  if (!readAt.isBefore(sentAt.add(bookingRefuteAfter))) {
    return const BookingJudgement(BookingVerdict.refuted);
  }
  return const BookingJudgement(BookingVerdict.pending);
}

// ---------------------------------------------------------------------------
// Arrival

/// Stations that can take the bike near [destination], nearest first,
/// without [exclude] (the planned one).
List<PlanStop> arrivalCandidates({
  required Iterable<Station> stations,
  required LatLng destination,
  int? exclude,
  int count = 5,
  int margin = 3,
}) => stations
    .where((s) => s.number != exclude && s.canReturn && s.stands > 0)
    .map(
      (s) => PlanStop(
        s,
        metres: metresBetween(destination, s.position),
        available: s.stands,
        tight: s.stands < margin,
      ),
    )
    .sortedBy<num>((p) => p.metres)
    .take(count)
    .toList();
