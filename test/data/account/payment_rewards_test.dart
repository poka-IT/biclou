import 'package:biclou/core/json.dart';
import 'package:biclou/data/account/models/common.dart';
import 'package:biclou/data/account/models/payment.dart';
import 'package:biclou/data/account/models/rewards.dart';
import 'package:biclou/data/account/models/trip.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_api.dart';

void main() {
  group('payment', () {
    test('payment method', () {
      final p = PaymentMethodInfo.fromJson(fixtureJson('payment.json')! as Json);
      expect(p.method, PaymentMethod.cb);
      expect(p.provider, 'CB_OGONE');
      expect(p.isValid, isTrue);
      expect(p.cardLast4, '4242');
      expect(p.cardExpiration, DateTime.utc(2028, 1, 31));
      expect(PaymentMethodInfo.fromJson(fixtureJson('payment.json')! as Json), p);
    });

    test('a new account has only an invalid id', () {
      final p = PaymentMethodInfo.fromJson({'id': 'x', 'paymentValid': false});
      expect(p.isValid, isFalse);
      expect(p.method, PaymentMethod.unknown);
      expect(p.cardLast4, isNull);
    });

    test('balance in cents, missing fields as zero', () {
      expect(Balance.fromJson({'due': 150, 'credit': '20'}), const Balance(due: 150, credit: 20));
    });

    test('transactions, with the sale lines of a detail', () {
      final txs = parseList(fixtureJson('transactions.json'), Transaction.fromJson, 'tx');
      expect(txs, hasLength(2));
      expect(txs[0].status, PaymentStatus.paid);
      expect(txs[0].nature, TransactionNature.subscription);
      expect(txs[0].amount, 100);
      expect(txs[0].sales, isEmpty);
      expect(txs[1].status, PaymentStatus.unknown);
      expect(txs[1].sales.map((s) => s.signedAmount), [100, -2]);
      expect(txs[1].sales.fold<int>(0, (sum, s) => sum + s.signedAmount), txs[1].amount);
    });

    test('a TRIP sale carries the full trip with station names', () {
      final sales = parseList(fixtureJson('sales.json'), Sale.fromJson, 'sale');
      final s = sales[0];
      expect(s.nature, TransactionNature.consumption);
      expect(s.subscriptionType, PlanType.st);
      expect(s.date, DateTime.utc(2026, 3, 2, 9, 38, 12));
      expect(s.info!.type, SaleInfoType.trip);
      expect(s.info!.id, '170000001');
      final trip = s.info!.trip!;
      expect(trip.startStationName, '2002 - STATION EXEMPLE A');
      expect(trip.endStationName, '2001 - STATION EXEMPLE B');
      expect(trip.bikeType, TripBikeType.electric);
      expect(trip.electricTripsCount, 1);
      expect(trip.overchargeAmount, 100);
      expect(trip.durationMinutes, 6);
    });

    test('a PERIOD sale carries the period id', () {
      final s = parseList(fixtureJson('sales.json'), Sale.fromJson, 'sale')[1];
      expect(s.info!.type, SaleInfoType.period);
      expect(s.info!.trip, isNull);
      expect(s.info!.periodId, '33333333-3333-4333-8333-333333333333');
      expect(s.platform, Platform.mobile);
    });

    test('an unknown subscription type reads as unknown', () {
      expect(
        Sale.fromJson({'id': 'x', 'subscriptionType': 'NEW'}).subscriptionType,
        PlanType.unknown,
      );
      expect(Sale.fromJson({'id': 'x'}).subscriptionType, PlanType.unknown);
    });

    test('checkout request and session', () {
      expect(const CheckoutRequest(returnUrl: 'biclou://checkout').toJson(), {
        'paymentMethods': ['CB'],
        'returnUrl': 'biclou://checkout',
      });
      final s = CheckoutSession.fromJson({'id': 'chk', 'redirectUrl': 'https://pay.example/x'});
      expect(s.id, 'chk');
      expect(() => CheckoutSession.fromJson({'id': 'chk'}), throwsFormatException);
    });
  });

  group('rewards', () {
    test('balance', () {
      final b = RewardsBalance.fromJson(fixtureJson('rewards.json')! as Json);
      expect(b.balance, 6);
      expect(b.autoSpend, isTrue);
      expect(b.total, 30);
      expect(RewardsBalance.fromJson(const {}), RewardsBalance.empty);
    });

    test('history page: "null" reference, date-only timestamp, unknown nature', () {
      final page = ApiPage.fromJson(
        fixtureJson('rewards_history.json'),
        RewardMovement.fromJson,
        'movement',
      );
      expect(page.isLast, isTrue);
      expect(page.size, 200);
      expect(page.items, hasLength(3));
      final credit = page.items[0];
      expect(credit.nature, RewardNature.ruleAchieved);
      expect(credit.reason, 'RATE_BIKE');
      expect(credit.reference, isNull);
      expect(credit.signedAmount, 5);
      final debit = page.items[1];
      expect(debit.nature, RewardNature.consumption);
      expect(debit.reference, '44444444-4444-4444-8444-444444444441');
      expect(debit.referenceType, 'TRIP');
      expect(debit.signedAmount, -4);
      final odd = page.items[2];
      expect(odd.nature, RewardNature.unknown);
      expect(odd.createdAt, DateTime.utc(2026, 2, 27));
    });

    test('a page computes isLast when the field is absent', () {
      final page = ApiPage.fromJson(
        {'content': <Object?>[], 'number': 0, 'totalPages': 2},
        RewardMovement.fromJson,
        'movement',
      );
      expect(page.isLast, isFalse);
      final bare = ApiPage.fromJson(<Object?>[], RewardMovement.fromJson, 'movement');
      expect(bare.isLast, isTrue);
    });

    test('configuration from the Toulouse capture', () {
      final c = RewardsConfiguration.fromJson(fixtureJson('rewards_configurations.json'));
      expect(c.rules, hasLength(9));
      expect(c.bookingCost, 10);
      expect(c.promocodeCost, 50);
      expect(c.rateBikeReward, 5);
      expect(c.rule(RewardRuleName.tripBonus)!.enabled, isFalse);
      expect(c.rule(RewardRuleName.migrateBonus)!.id, isNull);
      expect(c.rule(RewardRuleName.currency)!.type, RewardRuleType.valuation);
    });

    test('a disabled or absent booking rule hides the booking', () {
      final c = RewardsConfiguration.fromJson([
        {'name': 'BIKE_BOOKING', 'type': 'VALUATION', 'enable': false, 'reward': 10},
      ]);
      expect(c.bookingCost, isNull);
      expect(c.promocodeCost, isNull);
    });

    test('promocode reward', () {
      final r = PromocodeReward.fromJson({
        'promoCode': 'ABC123',
        'offerId': 1100801,
        'badgeId': '1100401',
        'badgeType': 'ACCOUNT',
        'rewardsSpent': 50,
      });
      expect(r.promoCode, 'ABC123');
      expect(r.badgeId, 1100401);
      expect(r.rewardsSpent, 50);
    });
  });
}
