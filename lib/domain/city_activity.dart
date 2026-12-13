/// What the account of a signed-in city has going on while the user looks
/// at another city: the map of that other city points back to it.
library;

import '../data/account/models/booking.dart';
import '../data/account/models/trip.dart';
import 'ride_pending.dart';

/// By priority: a ride (charged by the minute), an unlock or a booking
/// whose outcome is being verified, a running booking.
enum CityActivity { ride, verifying, booking }

/// The activity of one city's account from its ongoing trips, its
/// unsettled writes and its running booking; null when idle.
CityActivity? cityActivity({
  required List<OngoingTrip> ongoing,
  required List<PendingWrite> pending,
  Booking? booking,
}) {
  if (ongoing.isNotEmpty) return CityActivity.ride;
  if (pending.isNotEmpty) return CityActivity.verifying;
  if (booking != null) return CityActivity.booking;
  return null;
}

/// The city to point at from [current]: the strongest activity among the
/// other cities of [byCity], a tie going to the first by name so that the
/// choice does not change from one poll to the next.
({String contract, CityActivity activity})? activityElsewhere(
  String? current,
  Map<String, CityActivity?> byCity,
) {
  ({String contract, CityActivity activity})? best;
  for (final contract in byCity.keys.toList()..sort()) {
    final activity = byCity[contract];
    if (contract == current || activity == null) continue;
    if (best == null || activity.index < best.activity.index) {
      best = (contract: contract, activity: activity);
    }
  }
  return best;
}
