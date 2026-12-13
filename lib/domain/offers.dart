/// The offers tab's rules: the user's plans and their state, the offers on
/// sale by section, what can be bought in the app, prices
/// (docs/api.md §5.6, §6.5, §7.4).
library;

import 'dart:math' as math;

import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html;

import '../data/account/models/common.dart';
import '../data/account/models/offer.dart';
import '../data/account/models/subscription.dart';

// ---------------------------------------------------------------------------
// The user's plans

/// In the order the plans are listed.
enum PlanState { active, blocked, upcoming, ended }

/// One subscription as the "Votre formule" card shows it.
final class PlanView {
  const PlanView({
    required this.subscription,
    required this.state,
    this.period,
    this.offer,
    this.daysLeft,
    this.progress,
    this.blockingStatuses = const [],
  });

  final Subscription subscription;
  final PlanState state;

  /// The period covering now, else the latest one.
  final SubscriptionPeriod? period;

  /// The offer of [period], when the catalogue has it.
  final Offer? offer;

  /// Whole days until the end of [period], rounded up.
  final int? daysLeft;

  /// Share of [period] elapsed, 0 to 1.
  final double? progress;

  /// Statuses with `locking: true` (docs/api.md §7.4).
  final List<SubscriptionStatus> blockingStatuses;

  DateTime? get start => period?.validityStart;
  DateTime? get end => period?.validityEnd;
}

PlanView planView(Subscription s, Map<int, Offer> offers, DateTime now) {
  final period = s.periodAt(now) ?? s.lastPeriod;
  final start = period?.validityStart;
  final end = period?.validityEnd;
  final blocking = [
    for (final e in s.statuses)
      if (e.locking) e.status,
  ];
  final ended =
      s.hasStatus(SubscriptionStatus.expired) ||
      s.hasStatus(SubscriptionStatus.closed) ||
      (end != null && !now.isBefore(end));
  final upcoming =
      (start != null && now.isBefore(start)) || s.hasStatus(SubscriptionStatus.notValidYet);
  final state = ended
      ? PlanState.ended
      : upcoming
      ? PlanState.upcoming
      : (s.isLocked || blocking.isNotEmpty)
      ? PlanState.blocked
      : PlanState.active;
  int? daysLeft;
  if (end != null) {
    final minutes = end.difference(now).inMinutes;
    daysLeft = minutes <= 0 ? 0 : (minutes / Duration.minutesPerDay).ceil();
  }
  double? progress;
  if (start != null && end != null && end.isAfter(start)) {
    final f = now.difference(start).inSeconds / end.difference(start).inSeconds;
    progress = f.clamp(0.0, 1.0);
  }
  return PlanView(
    subscription: s,
    state: state,
    period: period,
    offer: period?.offerId == null ? null : offers[period!.offerId],
    daysLeft: daysLeft,
    progress: progress,
    blockingStatuses: blocking,
  );
}

int _byEnd(PlanView a, PlanView b) {
  final ea = a.end;
  final eb = b.end;
  if (ea == null && eb == null) return 0;
  if (ea == null) return 1;
  if (eb == null) return -1;
  return ea.compareTo(eb);
}

/// Plans in force or to come: active first, then blocked, then upcoming;
/// the soonest end first within each.
List<PlanView> currentPlans(Iterable<Subscription> subs, Map<int, Offer> offers, DateTime now) {
  final views = [
    for (final s in subs)
      if (planView(s, offers, now) case final v when v.state != PlanState.ended) v,
  ];
  return views..sort((a, b) {
    final byState = a.state.index.compareTo(b.state.index);
    return byState != 0 ? byState : _byEnd(a, b);
  });
}

/// Plans over, most recent end first.
List<PlanView> pastPlans(Iterable<Subscription> subs, Map<int, Offer> offers, DateTime now) {
  final views = [
    for (final s in subs)
      if (planView(s, offers, now) case final v when v.state == PlanState.ended) v,
  ];
  return views..sort((a, b) => _byEnd(b, a));
}

// ---------------------------------------------------------------------------
// Offers on sale

/// An offer as the list shows it, with what the account knows about it.
final class OfferEntry {
  const OfferEntry({required this.offer, this.owned = false, this.available, this.eligibility});

  final Offer offer;

  /// The account has a current plan of this offer.
  final bool owned;

  /// In `GET /accounts/{id}/offers`; null when signed out or when the
  /// server listed nothing.
  final bool? available;

  /// From `GET /accounts/{id}/offerGroups/{g}/offers`.
  final OfferEligibility? eligibility;
}

/// A section of the offers list: an offer group, or null for the offers
/// on sale outside every group.
final class OfferSection {
  const OfferSection(this.group, this.entries);

  final OfferGroup? group;
  final List<OfferEntry> entries;
}

/// The offers on sale at [now] on mobile (docs/api.md §6.5: keep only the
/// offers whose `platforms` contain `MOBILE`), by group in `position`
/// order, then the others. Empty sections are dropped.
List<OfferSection> offerSections({
  required List<OfferGroup> groups,
  required List<Offer> offers,
  required DateTime now,
  Set<int>? availableIds,
  Map<int, OfferEligibility> eligibility = const {},
  Set<int> ownedOfferIds = const {},
}) {
  final onSale = {
    for (final o in offers)
      if (o.isOnMobile && o.isValidAt(now)) o.id: o,
  };
  OfferEntry entry(Offer o) => OfferEntry(
    offer: o,
    owned: ownedOfferIds.contains(o.id),
    available: availableIds == null || availableIds.isEmpty ? null : availableIds.contains(o.id),
    eligibility: eligibility[o.id],
  );
  final sorted = [...groups]
    ..sort((a, b) => (a.position ?? 1 << 30).compareTo(b.position ?? 1 << 30));
  final placed = <int>{};
  final out = <OfferSection>[];
  for (final g in sorted) {
    final entries = <OfferEntry>[];
    for (final id in g.offerIds) {
      final o = onSale[id];
      if (o != null && placed.add(id)) entries.add(entry(o));
    }
    if (entries.isNotEmpty) out.add(OfferSection(g, entries));
  }
  final rest = [
    for (final o in onSale.values)
      if (!placed.contains(o.id)) entry(o),
  ];
  if (rest.isNotEmpty) out.add(OfferSection(null, rest));
  return out;
}

/// The badge a ticket purchase names: not the card sent by post
/// (`OWNER`), lowest `badgeOrder` first. The doc leaves the right badge of
/// a Toulouse ticket to the offer itself (docs/api.md §6.5).
Badge? purchaseBadge(Offer o) {
  final candidates = [
    for (final b in o.badges)
      if (b.type != BadgeType.owner) b,
  ]..sort((a, b) => (a.badgeOrder ?? 1 << 30).compareTo(b.badgeOrder ?? 1 << 30));
  return candidates.isEmpty ? null : candidates.first;
}

/// Whether Biclou sells [o]: short-term tickets and passes, through
/// `SHORT_TERM_SUBSCRIPTION_V2` (docs/api.md §6.5). Yearly plans need an
/// address, proofs and a card order (`LONG_TERM_SUBSCRIPTION_V2`, §7.5),
/// left to the operator's website.
bool sellsInApp(Offer o) =>
    (o.type == PlanType.st || o.type == PlanType.ct) && purchaseBadge(o) != null;

/// Why the buy button is not offered.
enum BuyBlock { none, notInApp, signedOut, ineligible, unavailable }

BuyBlock buyBlock(OfferEntry e, {required bool signedIn}) {
  if (!sellsInApp(e.offer)) return BuyBlock.notInApp;
  if (!signedIn) return BuyBlock.signedOut;
  if (e.eligibility?.eligible == false) return BuyBlock.ineligible;
  if (e.available == false) return BuyBlock.unavailable;
  return BuyBlock.none;
}

// ---------------------------------------------------------------------------
// Prices

enum PriceUnit { perMonth, perTicket, once }

PriceUnit priceUnit(Offer o) {
  if (o.paymentFrequency == PaymentFrequency.monthly) return PriceUnit.perMonth;
  if (o.type == PlanType.st || o.type == PlanType.ct) return PriceUnit.perTicket;
  return PriceUnit.once;
}

/// The price of [tickets] tickets from a quote: a reduction counts once
/// (docs/api.md §6.5).
int quoteTotal(Quote q, int tickets) => q.totalFor(math.max(1, tickets));

/// How many tickets one purchase may carry: the offer's `nbTickets`
/// (docs/api.md §6.5, §10.3).
int maxTickets(Offer o) => math.max(1, o.nbTickets ?? 1);

// ---------------------------------------------------------------------------
// Text

const _blocks = {
  'p',
  'div',
  'li',
  'ul',
  'ol',
  'h1',
  'h2',
  'h3',
  'h4',
  'h5',
  'h6',
  'tr',
  'table',
  'section',
  'article',
};
final _spaces = RegExp(r'\s+');

/// The text of an HTML description (offers, groups): tags dropped,
/// entities decoded, one line per block. Null when nothing is left.
String? plainText(String? source) {
  if (source == null || source.trim().isEmpty) return null;
  final buffer = StringBuffer();
  void walk(dom.Node n) {
    if (n is dom.Text) {
      buffer.write(n.text.replaceAll(_spaces, ' '));
      return;
    }
    if (n is dom.Element) {
      if (n.localName == 'br') {
        buffer.write('\n');
        return;
      }
      final block = _blocks.contains(n.localName);
      if (block) buffer.write('\n');
      n.nodes.forEach(walk);
      if (block) buffer.write('\n');
      return;
    }
    n.nodes.forEach(walk);
  }

  walk(html.parseFragment(source));
  final text = buffer
      .toString()
      .split('\n')
      .map((l) => l.replaceAll(_spaces, ' ').trim())
      .where((l) => l.isNotEmpty)
      .join('\n');
  return text.isEmpty ? null : text;
}
