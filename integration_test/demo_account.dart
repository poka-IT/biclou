// A fictional account for the screenshots: a yearly plan, a spare ticket,
// points. Answers from memory; no request leaves the device.

import 'package:biclou/data/account/account_api.dart';
import 'package:biclou/data/account/models/account.dart';
import 'package:biclou/data/account/models/booking.dart';
import 'package:biclou/data/account/models/common.dart';
import 'package:biclou/data/account/models/offer.dart';
import 'package:biclou/data/account/models/payment.dart';
import 'package:biclou/data/account/models/rewards.dart';
import 'package:biclou/data/account/models/subscription.dart';
import 'package:biclou/data/account/models/trip.dart';
import 'package:flutter/foundation.dart';

const demoTicketOffer = 1100801;
const demoYearlyOffer = 1100201;

/// The offers that name the subscriptions.
const demoOffers = [
  Offer(
    id: demoTicketOffer,
    title: 'Liberté 1 trajet',
    shortDescription: '<p>Usage occasionnel, sans engagement.</p>',
    type: PlanType.st,
    price: 100,
    duration: 1,
    paymentFrequency: PaymentFrequency.immediate,
    platforms: [Platform.mobile, Platform.web],
    badges: [Badge(id: 1100401, type: BadgeType.external)],
    nbTickets: 1,
  ),
  Offer(
    id: demoYearlyOffer,
    title: 'Au quotidien Essentiel',
    shortDescription: '<p>30 premières minutes gratuites.</p>',
    type: PlanType.lt,
    price: 175,
    paymentFrequency: PaymentFrequency.monthly,
    platforms: [Platform.mobile],
    badges: [Badge(id: 1100201, type: BadgeType.owner)],
  ),
];

/// Points: rating a bike earns some, a friend's ticket costs 50.
const demoRewardRules = RewardsConfiguration([
  RewardRule(
    name: RewardRuleName.rateBike,
    rawName: 'RATE_BIKE',
    type: RewardRuleType.rule,
    enabled: true,
    reward: 5,
  ),
  RewardRule(
    name: RewardRuleName.promocode,
    rawName: 'PROMOCODE',
    type: RewardRuleType.valuation,
    enabled: true,
    reward: 50,
  ),
  RewardRule(
    name: RewardRuleName.bikeBooking,
    rawName: 'BIKE_BOOKING',
    type: RewardRuleType.valuation,
    enabled: true,
    reward: 10,
  ),
]);

Subscription _subscription(String id, PlanType type, int offer) => Subscription(
  id: id,
  type: type,
  periods: [
    SubscriptionPeriod(
      id: 'p-$id',
      offerId: offer,
      validityStart: DateTime.utc(2026, 9),
      validityEnd: DateTime.utc(2027, 9),
    ),
  ],
);

/// The account API of the captures. The test sets [ongoing] and [finished]
/// as the story goes; any other call is printed and fails.
final class DemoAccountApi implements AccountApi {
  DemoAccountApi({required this.contract, this.accountId = 'demo-account'});

  @override
  final String contract;

  @override
  final String accountId;

  List<OngoingTrip> ongoing = const [];
  List<Trip> finished = const [];

  @override
  Future<List<Subscription>> usableSubscriptions() async => [
    _subscription('demo-yearly', PlanType.lt, demoYearlyOffer),
    _subscription('demo-ticket', PlanType.st, demoTicketOffer),
  ];

  @override
  Future<List<OngoingTrip>> ongoingTrips() async => ongoing;

  @override
  Future<List<Trip>> trips({
    Set<TripStatus> statuses = TripStatus.history,
    int? page,
    int? size,
  }) async => finished;

  @override
  Future<List<Booking>> bookings() async => const [];

  @override
  Future<RewardsBalance> rewards() async => const RewardsBalance(balance: 135);

  @override
  Future<Account> account() async => Account(id: accountId);

  @override
  Future<List<int>> stationBookmarks() async => const [];

  @override
  Future<PaymentMethodInfo> paymentMethod() async => const PaymentMethodInfo(isValid: true);

  @override
  dynamic noSuchMethod(Invocation invocation) {
    debugPrint('BICLOU-MISSING ${invocation.memberName}');
    return super.noSuchMethod(invocation);
  }
}
