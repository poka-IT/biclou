/// Renting bikes for friends on one account: each bike needs its own
/// ticket (CGAU 5.1: tickets are bought up to 5 at a time; a yearly plan
/// releases its holder's bike), and the account waits [releaseLock] between
/// two releases (docs/api.md §6.1 step 9, §6.7).
library;

import 'package:collection/collection.dart';

import '../data/account/models/common.dart';
import '../data/account/models/offer.dart';
import '../data/account/models/subscription.dart';
import '../data/account/models/trip.dart';
import 'offers.dart';

/// The tickets on the account that can release one more bike, the one
/// expiring first first: usable ([usable] are the subscriptions that can
/// unlock), not a yearly plan (it releases its holder's own bike), not
/// riding already (a trip in [ongoing] uses it), and not [mine], the one
/// kept for the user's own bike.
List<Subscription> spareTickets(
  List<Subscription> usable, {
  required Iterable<OngoingTrip> ongoing,
  required DateTime now,
  String? mine,
}) {
  final busy = {for (final t in ongoing) ?t.subscriptionId, ?mine};
  DateTime end(Subscription s) =>
      (s.periodAt(now) ?? s.lastPeriod)?.validityEnd ?? DateTime.utc(9999);
  return usable
      .where((s) => s.type != PlanType.lt && !busy.contains(s.id))
      .sortedBy<DateTime>(end)
      .toList();
}

/// What can pay for a friend's bike: a ticket already on the account, the
/// "inviter un ami" points, or a ticket to buy with the registered card.
final class FriendTicket {
  const FriendTicket({this.owned, this.pointsCost, this.pointsMissing, this.offer});

  /// A spare ticket: the friend's bike can be released with it now.
  final Subscription? owned;

  /// Points the "inviter un ami" ticket costs (`PROMOCODE`), null when the
  /// city has no such rule.
  final int? pointsCost;

  /// Points still missing for it; 0 when the balance is enough, null when
  /// unknown or without the rule.
  final int? pointsMissing;

  /// The ticket the app can buy (the city's default short-term offer, sold
  /// on mobile).
  final Offer? offer;

  bool get ready => owned != null;
  bool get canUsePoints => pointsCost != null && pointsMissing == 0;

  /// Price of [offer], in hundredths of the currency.
  int? get price => offer?.price;

  /// No ticket, no points, nothing to buy: the friend cannot ride with
  /// this account.
  bool get nothingOffered => !ready && !canUsePoints && offer == null;
}

/// [FriendTicket] from what the account holds. [ticketOffer] is the city's
/// default short-term offer (`default.short.term.offer.id`), [promocodeCost]
/// the `PROMOCODE` rule, [balance] the points of the account.
FriendTicket friendTicket({
  required List<Subscription> usable,
  required Iterable<OngoingTrip> ongoing,
  required DateTime now,
  String? mine,
  Offer? ticketOffer,
  int? promocodeCost,
  int? balance,
}) {
  final owned = spareTickets(usable, ongoing: ongoing, now: now, mine: mine).firstOrNull;
  final offer = ticketOffer != null && ticketOffer.isOnMobile && sellsInApp(ticketOffer)
      ? ticketOffer
      : null;
  return FriendTicket(
    owned: owned,
    pointsCost: promocodeCost,
    pointsMissing: promocodeCost == null || balance == null
        ? null
        : (promocodeCost - balance).clamp(0, promocodeCost),
    offer: offer,
  );
}
