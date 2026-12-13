import 'package:biclou/core/json.dart';
import 'package:biclou/data/account/models/common.dart';
import 'package:biclou/data/account/models/offer.dart';
import 'package:biclou/data/account/models/stats.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_api.dart';

void main() {
  group('Offer', () {
    late List<Offer> offers;

    setUp(() => offers = parseList(fixtureJson('offers.json'), Offer.fromJson, 'offer'));

    test('reads the Toulouse capture and skips the item without id', () {
      expect(offers.map((o) => o.id), [1100752, 1100801, 1101353]);
      expect(offers.every((o) => o.isOnMobile), isTrue);
    });

    test('reads a yearly plan with its badge, proof and renewal', () {
      final o = offers[2];
      expect(o.type, PlanType.lt);
      expect(o.price, 2600);
      expect(o.duration, 365);
      expect(o.paymentFrequency, PaymentFrequency.immediate);
      expect(o.paymentMethods, [PaymentMethod.cb]);
      expect(o.ageMin, 14);
      expect(o.validityStart, DateTime.utc(2025, 2, 24));
      final badge = o.badges.single;
      expect(badge.id, 1100401);
      expect(badge.type, BadgeType.external);
      expect(badge.amountReedit, 0);
      final proof = o.proofs.single;
      expect(proof.blocking, isTrue);
      expect(proof.appliesToAge(15), isTrue);
      expect(proof.appliesToAge(18), isFalse);
      expect(proof.appliesToAge(13), isFalse);
      expect(o.renewal!.manualOfferIds, [1100753, 1100804]);
      expect(o.renewal!.autoOfferIds, [1101353]);
      expect(o.renewal!.earlyPeriodDays, 30);
    });

    test('sale dates include the end day', () {
      final o = Offer.fromJson({
        'id': 1,
        'validityStart': '2026-01-01',
        'validityEnd': '2026-03-01',
      });
      expect(o.isValidAt(DateTime.utc(2025, 12, 31, 23)), isFalse);
      expect(o.isValidAt(DateTime.utc(2026, 1, 1)), isTrue);
      expect(o.isValidAt(DateTime.utc(2026, 3, 1, 23, 59)), isTrue);
      expect(o.isValidAt(DateTime.utc(2026, 3, 2)), isFalse);
    });

    test('offer groups', () {
      final groups = parseList(fixtureJson('offer_groups.json'), OfferGroup.fromJson, 'group');
      expect(groups.map((g) => g.position), [1, 2, 3]);
      expect(groups.last.offerIds, [1100801, 1100752]);
      expect(groups.first.platforms, [Platform.mobile, Platform.web]);
    });

    test('eligibility keeps an unknown detail', () {
      final list = parseList(
        [
          {'offerId': 1, 'eligible': true, 'eligibilityDetails': 'ELIGIBLE'},
          {'offerId': '2', 'eligible': false, 'eligibilityDetails': 'NEW_REASON'},
          {'eligible': true},
        ],
        OfferEligibility.fromJson,
        'eligibility',
      );
      expect(list, hasLength(2));
      expect(list[0].detail, EligibilityDetail.eligible);
      expect(list[1].offerId, 2);
      expect(list[1].detail, EligibilityDetail.unknown);
      expect(list[1].rawDetail, 'NEW_REASON');
    });
  });

  group('Quote', () {
    test('request sends every key, nulls included, in local wall time', () {
      final body = QuoteRequest(subscriptionStart: DateTime(2026, 3, 1, 10, 5, 9)).toJson();
      expect(body, {
        'supplements': <Object?>[],
        'promocode': null,
        'subscriptionStart': '2026-03-01T10:05:09',
        'birthDate': null,
        'paymentMethod': null,
        'deliveryType': null,
        'bikeModelId': null,
        'renewal': false,
      });
      expect(
        QuoteRequest(
          subscriptionStart: DateTime(2026, 3, 1),
          birthDate: '1990-01-01',
          paymentMethod: PaymentMethod.cb,
        ).toJson()['paymentMethod'],
        'CB',
      );
    });

    test('answer and ticket total', () {
      final q = Quote.fromJson(fixtureJson('quote.json')! as Json);
      expect(q.offerId, 1100801);
      expect(q.finalPrice, 100);
      expect(q.subscriptionEndDate, DateTime.utc(2026, 3, 2, 10, 12, 49, 712, 392));
      expect(q.itemSales.single.nature, TransactionNature.subscription);
      expect(q.totalFor(1), 100);
      expect(q.totalFor(3), 300);
      expect(const Quote(initialPrice: 100, reductionAmount: 50, finalPrice: 50).totalFor(2), 150);
    });
  });

  group('StatsSeries', () {
    late List<StatsSeries> series;

    setUp(() => series = parseList(fixtureJson('stats.json'), StatsSeries.fromJson, 'stats'));

    test('reads values in calendar order', () {
      final s = series[0];
      expect(s.type, StatsType.tripsCountsMechanical);
      expect(s.periodicity, StatsPeriod.week);
      expect(s.total, 1);
      expect(s.ordered.map((e) => e.key), StatsPeriod.week.buckets);
      expect(s.ordered.map((e) => e.value), [0, 0, 1, 0, 0, 0, 0]);
      expect(s.values['WEDNESDAY'], isA<int>());
    });

    test('keeps an unknown type, fractions, and appends unknown buckets', () {
      final s = series[2];
      expect(s.type, StatsType.unknown);
      expect(s.rawType, 'TRIPS_CO2');
      expect(s.total, 0.5);
      expect(s.ordered, hasLength(8));
      expect(s.ordered[2].value, 0.5);
      expect(s.ordered.last.key, 'HOLIDAY');
      expect(s.ordered.last.value, 2);
    });

    test('bucket names per period', () {
      expect(StatsPeriod.month.buckets, hasLength(31));
      expect(StatsPeriod.month.buckets.first, '1');
      expect(StatsPeriod.year.buckets.last, 'DECEMBER');
      expect(StatsPeriod.fromApi('DAY'), StatsPeriod.unknown);
    });
  });
}
