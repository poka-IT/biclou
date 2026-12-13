/// What a bike of a station's list offers besides its tap (which opens the
/// unlock screen on it): release it (drag right), book it (drag left),
/// report a problem. Biclou's choice, on top of the official rules of
/// docs/api.md §6.1, §6.2 and §6.4, which still apply in full when the
/// action runs.
library;

import '../data/account/models/booking.dart';
import '../data/stations/bike.dart';
import '../data/stations/station.dart';
import 'unlock.dart';

/// The actions a bike of the list offers.
final class BikeListActions {
  const BikeListActions({this.release = false, this.book = false, this.report = false});

  static const none = BikeListActions();

  final bool release;
  final bool book;
  final bool report;

  bool get any => release || book || report;
}

/// The actions [bike], docked at [station], offers to the account.
///
/// - Signed out: none (the tap still opens the unlock screen, which asks
///   to sign in).
/// - Release: the bike is available at this renting station, and booked by
///   nobody else. The full checks of [assessUnlock] run when it is asked.
/// - Book: [bookingOffered] (the contract and the points programme offer
///   bookings), the bike free with a stand, no running booking of the
///   account and none in flight ([bookingBusy]). Points and subscriptions
///   are checked when it is asked, as from the station's booking button.
/// - Report: any bike of the list.
BikeListActions bikeListActions({
  required bool signedIn,
  required Station station,
  required Bike bike,
  required bool bookingOffered,
  required Booking? booking,
  required bool bookingBusy,
  required DateTime now,
}) {
  if (!signedIn) return BikeListActions.none;
  final active = booking != null && isBookingActive(booking, now) ? booking : null;
  final mine = active != null && sameUuid(active.bikeId, bike.id);
  final rentable =
      station.canRent &&
      bike.stationNumber == station.number &&
      bike.status == BikeStatus.available;
  return BikeListActions(
    release: rentable && (!bike.isReserved || mine),
    book:
        bookingOffered &&
        rentable &&
        bike.isFree &&
        bike.standNumber != null &&
        active == null &&
        !bookingBusy,
    report: true,
  );
}

/// A release asked from the list sends on its own only this long after the
/// gesture. Later (slow reads), the unlock screen waits for its own swipe.
const quickReleaseWindow = Duration(seconds: 10);

/// Whether a release asked from the list at [askedAt] may leave without the
/// unlock screen's swipe: only when that screen, open on the bike, would
/// have nothing to show before its swipe.
///
/// [assessment] is the unlock screen's own. It must have no block and no
/// warning (position unknown or imprecise, ride ongoing, another booking),
/// a subscription must pay ([hasSubscription]), the server's lock between
/// two unlocks must be over ([lockedUntil], docs/api.md §6.1 step 9), the
/// booking and the ongoing trips must have been read ([factsRead]: without
/// them the assessment may miss a booking or a ride), and [now] must be
/// within [quickReleaseWindow] of [askedAt]. Otherwise the unlock screen
/// stays open on the bike and shows why.
bool releasesAtOnce({
  required UnlockAssessment assessment,
  required bool hasSubscription,
  required DateTime? lockedUntil,
  required DateTime askedAt,
  required bool factsRead,
  required DateTime now,
}) {
  final elapsed = now.difference(askedAt);
  return assessment.canSend &&
      assessment.warnings.isEmpty &&
      hasSubscription &&
      factsRead &&
      (lockedUntil == null || !now.isBefore(lockedUntil)) &&
      !elapsed.isNegative &&
      elapsed < quickReleaseWindow;
}
