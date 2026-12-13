import 'package:biclou/data/account/models/common.dart';
import 'package:biclou/data/account/models/offer.dart';
import 'package:biclou/data/account/models/subscription.dart';
import 'package:biclou/domain/offers.dart';
import 'package:flutter_test/flutter_test.dart';

Subscription _sub(
  String id, {
  DateTime? start,
  DateTime? end,
  int? offerId,
  bool locked = false,
  List<SubscriptionStatusEntry> statuses = const [],
  PlanType type = PlanType.lt,
}) => Subscription(
  id: id,
  type: type,
  isLocked: locked,
  statuses: statuses,
  periods: [
    if (start != null || end != null)
      SubscriptionPeriod(id: 'p-$id', offerId: offerId, validityStart: start, validityEnd: end),
  ],
);

Offer _offer(
  int id, {
  PlanType type = PlanType.ct,
  List<Platform> platforms = const [Platform.mobile],
  List<Badge> badges = const [Badge(id: 1, type: BadgeType.external)],
  PaymentFrequency frequency = PaymentFrequency.immediate,
  DateTime? validityEnd,
}) => Offer(
  id: id,
  title: 'Offre $id',
  type: type,
  platforms: platforms,
  badges: badges,
  paymentFrequency: frequency,
  validityEnd: validityEnd,
);

void main() {
  final now = DateTime.utc(2026, 12, 12, 10);

  group('planView', () {
    test('an active plan: days left and progress through the period', () {
      final v = planView(
        _sub('a', start: DateTime.utc(2026, 7, 2), end: DateTime.utc(2027, 7, 2), offerId: 7),
        {7: _offer(7)},
        now,
      );
      expect(v.state, PlanState.active);
      expect(v.offer?.id, 7);
      expect(v.daysLeft, 202);
      expect(v.progress, closeTo(0.44, 0.01));
    });

    test('a locked subscription, or a locking status, is blocked', () {
      final period = (start: DateTime.utc(2026, 1, 1), end: DateTime.utc(2027, 1, 1));
      expect(
        planView(_sub('a', start: period.start, end: period.end, locked: true), {}, now).state,
        PlanState.blocked,
      );
      final v = planView(
        _sub(
          'b',
          start: period.start,
          end: period.end,
          statuses: const [
            SubscriptionStatusEntry(
              status: SubscriptionStatus.incompleteFile,
              value: 'INCOMPLETE_FILE',
              locking: true,
            ),
          ],
        ),
        {},
        now,
      );
      expect(v.state, PlanState.blocked);
      expect(v.blockingStatuses, [SubscriptionStatus.incompleteFile]);
    });

    test('a period that has not started is upcoming', () {
      final v = planView(
        _sub('a', start: DateTime.utc(2027, 1, 1), end: DateTime.utc(2027, 2, 1)),
        {},
        now,
      );
      expect(v.state, PlanState.upcoming);
      expect(v.progress, 0);
    });

    test('a period over, or an expired or closed status, is ended', () {
      expect(
        planView(
          _sub('a', start: DateTime.utc(2026, 1, 1), end: DateTime.utc(2026, 2, 1)),
          {},
          now,
        ).state,
        PlanState.ended,
      );
      final closed = _sub(
        'b',
        start: DateTime.utc(2026, 12, 1),
        end: DateTime.utc(2027, 1, 1),
        statuses: const [
          SubscriptionStatusEntry(status: SubscriptionStatus.closed, value: 'CLOSED'),
        ],
      );
      expect(planView(closed, {}, now).state, PlanState.ended);
    });

    test('a subscription without any period is shown without dates', () {
      final v = planView(_sub('a'), {}, now);
      expect(v.state, PlanState.active);
      expect(v.daysLeft, isNull);
      expect(v.progress, isNull);
    });

    test('current plans exclude ended ones, active first; past plans newest first', () {
      final subs = [
        _sub('future', start: DateTime.utc(2027, 1, 1), end: DateTime.utc(2027, 2, 1)),
        _sub('active', start: DateTime.utc(2026, 7, 2), end: DateTime.utc(2027, 7, 2)),
        _sub('old', start: DateTime.utc(2025, 1, 1), end: DateTime.utc(2025, 2, 1)),
        _sub('older', start: DateTime.utc(2024, 1, 1), end: DateTime.utc(2024, 2, 1)),
      ];
      expect(currentPlans(subs, {}, now).map((v) => v.subscription.id), ['active', 'future']);
      expect(pastPlans(subs, {}, now).map((v) => v.subscription.id), ['old', 'older']);
    });
  });

  group('offerSections', () {
    final groups = [
      const OfferGroup(id: 2, title: 'À l\'occasion', offerIds: [10, 11], position: 2),
      const OfferGroup(id: 1, title: 'Au quotidien', offerIds: [20], position: 1),
    ];
    final offers = [
      _offer(10),
      _offer(11, platforms: const [Platform.web]),
      _offer(20, type: PlanType.lt, frequency: PaymentFrequency.monthly),
      _offer(30),
      _offer(40, validityEnd: DateTime.utc(2026, 1, 1)),
    ];

    test('groups in position order, mobile offers on sale only, the rest in a last section', () {
      final sections = offerSections(groups: groups, offers: offers, now: now);
      expect(sections.map((s) => s.group?.id), [1, 2, null]);
      expect(sections[1].entries.map((e) => e.offer.id), [10]);
      expect(sections[2].entries.map((e) => e.offer.id), [30]);
    });

    test('signed out: no eligibility, nothing owned', () {
      final e = offerSections(groups: groups, offers: offers, now: now)[1].entries.single;
      expect(e.owned, isFalse);
      expect(e.eligibility, isNull);
      expect(e.available, isNull);
    });

    test('signed in: owned offers, account availability and eligibility', () {
      final sections = offerSections(
        groups: groups,
        offers: offers,
        now: now,
        availableIds: {10},
        eligibility: {
          20: const OfferEligibility(
            offerId: 20,
            eligible: false,
            detail: EligibilityDetail.alreadyValidSubscription,
          ),
        },
        ownedOfferIds: {20},
      );
      final lt = sections[0].entries.single;
      expect(lt.owned, isTrue);
      expect(lt.eligibility?.eligible, isFalse);
      expect(lt.available, isFalse);
      expect(sections[1].entries.single.available, isTrue);
    });

    test('an empty availability list from the server restricts nothing', () {
      final sections = offerSections(
        groups: groups,
        offers: offers,
        now: now,
        availableIds: const {},
      );
      expect(sections[1].entries.single.available, isNull);
    });
  });

  group('buyability', () {
    test('tickets (ST, CT) with a badge sell in the app; yearly plans do not', () {
      expect(sellsInApp(_offer(1, type: PlanType.ct)), isTrue);
      expect(sellsInApp(_offer(1, type: PlanType.st)), isTrue);
      expect(sellsInApp(_offer(1, type: PlanType.lt)), isFalse);
      expect(sellsInApp(_offer(1, badges: const [])), isFalse);
    });

    test('the purchase badge avoids the posted card and follows badgeOrder', () {
      final o = _offer(
        1,
        badges: const [
          Badge(id: 1, type: BadgeType.owner, badgeOrder: 0),
          Badge(id: 3, type: BadgeType.external, badgeOrder: 2),
          Badge(id: 2, type: BadgeType.ticket, badgeOrder: 1),
        ],
      );
      expect(purchaseBadge(o)?.id, 2);
      expect(purchaseBadge(_offer(2, badges: const [Badge(id: 9, type: BadgeType.owner)])), isNull);
    });

    test('buyBlock says why an offer cannot be bought', () {
      final ticket = OfferEntry(offer: _offer(1));
      expect(buyBlock(ticket, signedIn: false), BuyBlock.signedOut);
      expect(buyBlock(ticket, signedIn: true), BuyBlock.none);
      expect(
        buyBlock(OfferEntry(offer: _offer(2, type: PlanType.lt)), signedIn: true),
        BuyBlock.notInApp,
      );
      expect(
        buyBlock(
          OfferEntry(
            offer: _offer(1),
            eligibility: const OfferEligibility(offerId: 1, eligible: false),
          ),
          signedIn: true,
        ),
        BuyBlock.ineligible,
      );
      expect(
        buyBlock(OfferEntry(offer: _offer(1), available: false), signedIn: true),
        BuyBlock.unavailable,
      );
    });
  });

  group('price', () {
    test('monthly per month, tickets per ticket, the rest once', () {
      expect(
        priceUnit(_offer(1, type: PlanType.lt, frequency: PaymentFrequency.monthly)),
        PriceUnit.perMonth,
      );
      expect(priceUnit(_offer(1, type: PlanType.ct)), PriceUnit.perTicket);
      expect(priceUnit(_offer(1, type: PlanType.st)), PriceUnit.perTicket);
      expect(priceUnit(_offer(1, type: PlanType.lt)), PriceUnit.once);
    });

    test('a quote total counts the reduction once (docs/api.md §6.5)', () {
      const q = Quote(initialPrice: 100, finalPrice: 80);
      expect(quoteTotal(q, 1), 80);
      expect(quoteTotal(q, 3), 280);
      expect(quoteTotal(q, 0), 80);
    });

    test('ticket count is bounded by the offer', () {
      expect(maxTickets(_offer(1)), 1);
      expect(maxTickets(const Offer(id: 1, nbTickets: 5)), 5);
      expect(maxTickets(const Offer(id: 1, nbTickets: 0)), 1);
    });
  });

  group('plainText', () {
    test('drops the tags, decodes entities, collapses spaces', () {
      expect(
        plainText('<b>30   min</b>&nbsp;<i>gratuites</i>,\n 1&nbsp;&euro; le trajet'),
        '30 min gratuites, 1 € le trajet',
      );
    });

    test('list items and line breaks become lines', () {
      expect(
        plainText('<ul><li>Un</li><li>Deux</li></ul>Trois<br>Quatre'),
        'Un\nDeux\nTrois\nQuatre',
      );
    });

    test('keeps paragraphs apart', () {
      expect(plainText('<p>Un</p><p>Deux</p>'), 'Un\nDeux');
    });

    test('null and blank give null', () {
      expect(plainText(null), isNull);
      expect(plainText('  <p> </p> '), isNull);
    });
  });
}
