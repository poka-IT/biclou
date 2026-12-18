import 'dart:async';

import 'package:clock/clock.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../core/log/log.dart';
import '../core/pref_keys.dart';
import '../data/account/models/booking.dart';
import '../data/account/models/defect.dart';
import '../data/account/models/offer.dart';
import '../data/account/models/rewards.dart';
import '../data/account/models/subscription.dart';
import '../data/account/models/trip.dart';
import '../domain/ride.dart';
import '../domain/ride_alerts.dart';
import 'account.dart';
import 'app_lifecycle.dart';
import 'environment.dart';
import 'services.dart';

part 'ride.g.dart';

/// The subscriptions that can unlock or book a bike (docs/api.md §6.1 step
/// 3). Null when signed out.
@riverpod
Future<List<Subscription>?> rideSubscriptions(Ref ref) async {
  final api = ref.watch(accountApiProvider);
  return api?.usableSubscriptions();
}

/// The trips in progress on the account, the user's and their friends'
/// (one account may ride several bikes, docs/api.md §6.7), polled while
/// listened to: in front, every [ridePollPeriod] during a ride, every
/// [idlePollPeriod] otherwise (a ride started with a card at the dock shows
/// up too); in the background at [ongoingPollPeriod]'s slower pace;
/// [failedPollPeriod] after a failure (docs/api.md §6.3). Null when signed
/// out. The ride alerts (lib/state/ride_alerts.dart) listen to it for the
/// whole session.
///
/// The timer is armed after the answer, since its period depends on it;
/// requests never overlap and the previous value stays shown meanwhile.
@riverpod
class OngoingRides extends _$OngoingRides {
  int _generation = 0;
  Timer? _timer;

  @override
  Future<List<OngoingTrip>?> build() async {
    final generation = ++_generation;
    _timer?.cancel();
    _timer = null;
    final api = ref.watch(accountApiProvider);
    ref.onDispose(() {
      _generation++;
      _timer?.cancel();
      _timer = null;
    });
    if (api == null) return null;
    try {
      final trips = await api.ongoingTrips();
      if (generation != _generation || !ref.mounted) return state.value;
      _arm(trips);
      return trips;
    } catch (_) {
      if (generation != _generation || !ref.mounted) return state.value;
      _timer = Timer(failedPollPeriod, ref.invalidateSelf);
      rethrow;
    }
  }

  /// Replaces the known rides with a fresh list another provider (such as
  /// unlock verification) just read, and re-arms the poll timer on its new
  /// pace without sending a second request.
  void report(List<OngoingTrip> trips) {
    if (!ref.mounted || ref.read(accountApiProvider) == null) return;
    _generation++;
    state = AsyncData(trips);
    _arm(trips);
  }

  void _arm(List<OngoingTrip> trips) {
    _timer?.cancel();
    final period = ongoingPollPeriod(
      trips,
      foreground: ref.read(appForegroundProvider),
      now: clock.now(),
    );
    _timer = Timer(period, ref.invalidateSelf);
  }
}

/// The trip the ride screens follow: the latest started of
/// [ongoingRides]. Null when signed out or not riding.
@riverpod
Future<OngoingTrip?> currentRide(Ref ref) async {
  final trips = await ref.watch(ongoingRidesProvider.future);
  return trips == null ? null : currentTrip(trips);
}

/// The account's running booking, or null. Bookings only exist in the
/// contracts that declare `bike.booking.duration`; the caller passes that
/// fact so that other cities cost no request. Re-read when it ends;
/// invalidated after a booking or an unlock of this app.
@riverpod
Future<Booking?> rideBooking(Ref ref, bool offered) async {
  final api = ref.watch(accountApiProvider);
  if (api == null || !offered) return null;
  final booking = runningBooking(await api.bookings(), clock.now());
  final end = booking?.endTime;
  if (end != null && ref.mounted) {
    final timer = Timer(
      end.difference(clock.now()) + const Duration(seconds: 1),
      ref.invalidateSelf,
    );
    ref.onDispose(timer.cancel);
  }
  return booking;
}

/// Points balance of the account (the booking price is in points). Null
/// when signed out.
@riverpod
Future<RewardsBalance?> rideRewardsBalance(Ref ref) async {
  final api = ref.watch(accountApiProvider);
  return api?.rewards();
}

/// The points programme of [contract]: booking price, rating reward.
@riverpod
Future<RewardsConfiguration> rideRewardsRules(Ref ref, String contract) =>
    ref.watch(contractContentApiProvider(contract)).rewardsConfiguration();

/// "Je déconseille" reasons of [contract] (docs/api.md §6.4).
@riverpod
Future<List<DefectTypeGroup>> rideDefectGroups(Ref ref, String contract) =>
    ref.watch(contractContentApiProvider(contract)).defectTypeGroups();

/// The offers of [contract] by id, to name a subscription by its offer.
@riverpod
Future<Map<int, Offer>> rideOffers(Ref ref, String contract) async {
  final offers = await ref.watch(contractContentApiProvider(contract)).offers();
  return {for (final o in offers) o.id: o};
}

/// The last trip when it can still be rated (docs/api.md §6.4) and its
/// invitation was not closed on the map ([dismiss]), else null. Read once,
/// again when a followed ride ends, and dropped when the 3-hour window
/// closes: by a timer, and on the way back to the front, since the timer
/// may not have fired out of the front (an invitation still shown 16 min
/// after its window, 2026-12-16).
@riverpod
class RideRatingInvitation extends _$RideRatingInvitation {
  @override
  Future<Trip?> build() async {
    final api = ref.watch(accountApiProvider);
    if (api == null) return null;
    final prefs = ref.watch(preferencesProvider);
    ref.listen(currentRideProvider, (previous, next) {
      if (previous?.value != null && next.hasValue && next.value == null) ref.invalidateSelf();
    });
    DateTime? closes;
    ref.listen(appForegroundProvider, (_, front) {
      final at = closes;
      if (front && at != null && !clock.now().isBefore(at)) ref.invalidateSelf();
    });
    final trips = await api.trips(statuses: const {TripStatus.finished}, page: 0, size: 5);
    final now = clock.now();
    final trip = ratingInvitation(trips, now, dismissed: prefs.getString(PrefKeys.ratingDismissed));
    final end = trip?.endedAt;
    if (end != null && ref.mounted) {
      closes = end.add(TripRating.window);
      final timer = Timer(closes.difference(now), ref.invalidateSelf);
      ref.onDispose(timer.cancel);
    }
    return trip;
  }

  /// No more invitation for this trip; the next trip invites again.
  void dismiss() {
    final trip = state.value;
    if (trip == null) return;
    state = const AsyncData(null);
    ref.read(preferencesProvider).setString(PrefKeys.ratingDismissed, trip.id).ignore();
    log.i('ride', 'rating invitation dismissed', {'trip': trip.id});
  }
}

/// A trip that just left `trips/ongoing`, looked up in the history: read
/// every [rideEndHistoryRetry] until it appears, for [rideEndHistoryWait]
/// at most (docs/api.md §6.3).
@riverpod
class EndedTrip extends _$EndedTrip {
  DateTime? _since;

  @override
  Future<EndedTripLookup> build(String tripId) async {
    final api = ref.watch(accountApiProvider);
    if (api == null) return const EndedTripLookup(givenUp: true);
    final since = _since ??= clock.now();
    Timer? timer;
    ref.onDispose(() => timer?.cancel());
    try {
      final history = await api.trips(statuses: const {TripStatus.finished}, page: 0, size: 10);
      final lookup = lookupEndedTrip(
        tripId: tripId,
        history: history,
        since: since,
        now: clock.now(),
      );
      if (lookup.retryIn != null && ref.mounted) timer = Timer(lookup.retryIn!, ref.invalidateSelf);
      if (lookup.givenUp) {
        log.w('ride', 'ended trip not in the history after the wait', data: {'trip': tripId});
      }
      return lookup;
    } catch (_) {
      if (ref.mounted && clock.now().isBefore(since.add(rideEndHistoryWait))) {
        timer = Timer(rideEndHistoryRetry, ref.invalidateSelf);
      }
      rethrow;
    }
  }
}
