/// The ride outside the app: how often `trips/ongoing` is read in the
/// background, what the ride notifications say and when they change, and
/// what the end of ride screen can tell of the ride (docs/api.md §6.3).
library;

import 'package:collection/collection.dart';

import '../core/ride_alerts.dart';
import '../data/account/models/trip.dart';
import '../data/stations/station.dart';
import 'ride.dart';
import 'ride_pending.dart';

// ---------------------------------------------------------------------------
// Reading trips/ongoing

/// Pace in the background during a ride, the app held alive by the ride
/// notification and the processor by [rideWakeUntil]: the bike docked with
/// the phone in a pocket buzzes within 10 s of the server closing the trip
/// (Vélo'v+ reads every 20 s, docs/api.md §6.3).
const rideBackgroundPollPeriod = Duration(seconds: 10);

/// Pace in the background with no ride to follow: a ride started with a
/// card at the dock still shows up, at almost no cost. Coming back to the
/// front reads at once.
const idleBackgroundPollPeriod = Duration(minutes: 5);

/// The background follow-up of a ride stops this long after its start, as
/// Vélo'v+ stops reading 3 h after the start (docs/api.md §6.3).
const rideWatchLimit = Duration(hours: 3);

/// When to read `trips/ongoing` again after a successful read of [trips].
/// In front: [ridePollPeriod] or [idlePollPeriod]. In the background:
/// [rideBackgroundPollPeriod] during a ride within [rideWatchLimit], else
/// [idleBackgroundPollPeriod].
Duration ongoingPollPeriod(
  List<OngoingTrip> trips, {
  required bool foreground,
  required DateTime now,
}) {
  final riding = trips.isNotEmpty;
  if (foreground) return riding ? ridePollPeriod : idlePollPeriod;
  return riding && !rideWatchExpired(trips, now)
      ? rideBackgroundPollPeriod
      : idleBackgroundPollPeriod;
}

/// How long after the start of a ride the phone's processor is kept
/// running out of the front. Android vitals counts a session as excessive
/// from 2 h of partial wake locks in 24 h; most rides end well within the
/// hour.
const rideWakeLimit = Duration(hours: 1);

/// Margin past [UnlockAttempt.refuteAt] while keeping the processor awake
/// during unlock verification: lets the last read finish before sleeping.
const unlockWakeMargin = Duration(seconds: 15);

/// Hard cap on how long an unsettled unlock holds the processor awake out
/// of the front (even offline, it never leaks battery).
const unlockWakeLimit = Duration(minutes: 3);

/// Until when an active unlock keeps the processor running out of the
/// front: [unlockWakeMargin] past its refutation instant, capped at
/// [unlockWakeLimit] after the send.
DateTime unlockWakeUntil(PendingWrite write) {
  final target = write.attempt.refuteAt.add(unlockWakeMargin);
  final cap = write.sentAt.add(unlockWakeLimit);
  return target.isBefore(cap) ? target : cap;
}

/// Until when the processor is kept running during a ride or an active
/// unlock, out of the front (screen off included): the later of
/// [rideWakeLimit] after the latest trip start and [unlockUntil]. Without
/// it, Android sleeps with the screen off and the background reads wait for
/// the next wake-up: Dart's timers count `CLOCK_MONOTONIC`, which stops
/// while the device sleeps. Null lets it sleep: in front, where the screen
/// keeps it awake; nothing to follow; past the limit.
DateTime? rideWakeUntil(
  List<OngoingTrip> trips, {
  required bool foreground,
  required DateTime now,
  DateTime? unlockUntil,
}) {
  if (foreground) return null;
  final rideUntil = currentTrip(trips)?.startedAt?.add(rideWakeLimit);
  final candidates = [
    if (rideUntil != null && now.isBefore(rideUntil)) rideUntil,
    if (unlockUntil != null && now.isBefore(unlockUntil)) unlockUntil,
  ];
  if (candidates.isEmpty) return null;
  return candidates.reduce((a, b) => a.isAfter(b) ? a : b);
}

/// The latest started of [trips] began [rideWatchLimit] ago or more. A
/// trip without a start time never expires.
bool rideWatchExpired(List<OngoingTrip> trips, DateTime now) {
  final start = currentTrip(trips)?.startedAt;
  return start != null && !now.isBefore(start.add(rideWatchLimit));
}

// ---------------------------------------------------------------------------
// Starts and ends

/// What changed between two reads of `trips/ongoing`, by trip id.
final class RideChange {
  const RideChange({this.started = const [], this.ended = const []});

  /// In the new read, not in the previous one.
  final List<OngoingTrip> started;

  /// In the previous read, not in the new one: the bike was docked. Each
  /// keeps what was last read of it.
  final List<OngoingTrip> ended;

  bool get isEmpty => started.isEmpty && ended.isEmpty;
}

RideChange diffRides(List<OngoingTrip> before, List<OngoingTrip> after) {
  final was = {for (final t in before) t.id};
  final now = {for (final t in after) t.id};
  return RideChange(
    started: [
      for (final t in after)
        if (!was.contains(t.id)) t,
    ],
    ended: [
      for (final t in before)
        if (!now.contains(t.id)) t,
    ],
  );
}

/// A trip seen leaving `trips/ongoing` at [seenAt].
final class EndedRide {
  const EndedRide(this.trip, {required this.seenAt});

  final OngoingTrip trip;
  final DateTime seenAt;
}

/// Station name by number, null when unknown.
typedef StationNames = String? Function(int number);

/// Minutes from [start] to [end], rounded up like the API's `duration`,
/// at least 1.
int _minutesUp(DateTime start, DateTime end) {
  final seconds = end.difference(start).inSeconds;
  return seconds <= 60 ? 1 : (seconds / 60).ceil();
}

// ---------------------------------------------------------------------------
// The notifications

/// The unlocking notification for an active [PendingWrite], or null when
/// no unlock is awaiting its trip start.
UnlockingAlert? unlockingAlert(PendingWrite? write) => write == null
    ? null
    : UnlockingAlert(
        tripId: write.id,
        stationNumber: write.stationNumber,
        bikeNumber: write.bikeNumber,
        standNumber: write.standNumber,
        released: write.released,
      );

/// The ride in progress notification for [trips]: the latest started trip
/// (as the ride screen), and how many bikes the account rides. Null when
/// there is nothing to follow: no trip, no start time, or past
/// [rideWatchLimit].
RidingAlert? ridingAlert(
  List<OngoingTrip> trips, {
  required StationNames names,
  required DateTime now,
}) {
  final trip = currentTrip(trips);
  final start = trip?.startedAt;
  if (trip == null || start == null || rideWatchExpired(trips, now)) return null;
  final from = trip.startStation;
  return RidingAlert(
    tripId: trip.id,
    startedAt: start,
    bikeNumber: trip.bikeNumber,
    startStation: from == null ? null : names(from),
    bikes: trips.length,
  );
}

/// The end of [ended] as soon as it is seen: the duration estimated up to
/// the read that saw it; the arrival is only known from the history.
DockedAlert dockedAlertSeen(EndedRide ended) {
  final start = ended.trip.startedAt;
  return DockedAlert(
    tripId: ended.trip.id,
    minutes: start == null ? null : _minutesUp(start, ended.seenAt),
    estimated: start != null,
  );
}

/// The end of [trip] as the history tells it. The name of a sale (the
/// billed copy) wins over the catalogue's.
DockedAlert dockedAlertFromHistory(Trip trip, {required StationNames names}) {
  final end = trip.endStation;
  final minutes = rideMinutes(trip: trip);
  return DockedAlert(
    tripId: trip.id,
    minutes: minutes.minutes,
    estimated: minutes.estimated,
    station: trip.endStationName ?? (end == null ? null : names(end)),
    stand: trip.endStand,
    endedAt: trip.endedAt,
  );
}

/// The ride is still open at the follow-up limit.
StillRidingAlert stillRidingAlert(List<OngoingTrip> trips) {
  final trip = currentTrip(trips)!;
  return StillRidingAlert(tripId: trip.id, after: rideWatchLimit, bikeNumber: trip.bikeNumber);
}

// ---------------------------------------------------------------------------
// The end of ride screen

/// How long the ride lasted: the API's `duration`, else the history's
/// start and end times, else an estimate from the read that saw the end.
({int? minutes, bool estimated}) rideMinutes({Trip? trip, EndedRide? seen}) {
  if (trip?.durationMinutes case final m?) return (minutes: m, estimated: false);
  final start = trip?.startedAt;
  final end = trip?.endedAt;
  if (start != null && end != null) return (minutes: _minutesUp(start, end), estimated: false);
  final seenStart = seen?.trip.startedAt;
  if (seen != null && seenStart != null) {
    return (minutes: _minutesUp(seenStart, seen.seenAt), estimated: true);
  }
  return (minutes: null, estimated: false);
}

/// The two stations of an ended trip, from the catalogue.
final class EndedRoute {
  const EndedRoute({this.from, this.to});

  final Station? from;
  final Station? to;

  /// Docked where it was taken: there is no route to draw.
  bool get sameStation => from != null && to != null && from!.number == to!.number;

  /// Both stations are known and differ: the street route between them is
  /// worth asking. The trip carries no track (docs/api.md §6.3), so the
  /// route is an estimate.
  bool get canRoute => from != null && to != null && !sameStation;
}

EndedRoute endedRoute(Trip trip, Iterable<Station> stations) {
  Station? find(int? n) => n == null ? null : stations.firstWhereOrNull((s) => s.number == n);
  return EndedRoute(from: find(trip.startStation), to: find(trip.endStation));
}

/// The end screen opens by itself for this long after the end was seen,
/// when the app is in front or comes back to it.
const endScreenOpenWindow = Duration(minutes: 15);

bool opensEndScreen(EndedRide ended, DateTime now) =>
    now.isBefore(ended.seenAt.add(endScreenOpenWindow));

/// Whether [trip] ended recently enough to show its end notification and
/// open its end screen when confirmed straight from the history.
bool recentFinishedTrip(Trip trip, DateTime now) =>
    trip.endedAt != null && now.isBefore(trip.endedAt!.add(endScreenOpenWindow));
