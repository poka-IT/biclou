import 'dart:typed_data';

import 'package:biclou/core/error/failure.dart';
import 'package:biclou/core/kv_store.dart';
import 'package:biclou/data/account/account_api.dart';
import 'package:biclou/data/account/contract_content_api.dart';
import 'package:biclou/data/account/models/account.dart';
import 'package:biclou/data/account/models/cgau.dart';
import 'package:biclou/data/account/models/common.dart';
import 'package:biclou/data/account/models/document.dart';
import 'package:biclou/data/account/models/offer.dart';
import 'package:biclou/data/account/models/payment.dart';
import 'package:biclou/data/account/models/process.dart';
import 'package:biclou/data/account/models/stats.dart';
import 'package:biclou/data/account/models/subscription.dart';
import 'package:biclou/data/account/models/trip.dart';
import 'package:biclou/data/api/api_client.dart';
import 'package:biclou/data/contract/contract.dart';
import 'package:biclou/state/account.dart';
import 'package:biclou/state/city.dart';
import 'package:biclou/state/environment.dart';
import 'package:biclou/state/services.dart';
import 'package:biclou/state/session.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

import '../support/fakes.dart';

// Fakes shared by the activity and offers tests (state and widgets).

/// An [AccountApi] answering canned data and recording the writes.
class FakeAccountApi implements AccountApi {
  FakeAccountApi({this.contract = 'toulouse', this.accountId = 'acc-1'});

  @override
  final String contract;
  @override
  final String accountId;

  /// Page index to trips; a missing page is empty.
  Map<int, List<Trip>> tripPages = {};
  final tripPageCalls = <int?>[];

  /// Thrown by [trips] for these pages.
  Map<int, Object> tripErrors = {};

  /// When set, [trips] waits for it: the test decides when the network
  /// answers.
  Future<void>? tripGate;

  List<Sale> tripSales = [];
  List<Sale> periodSales = [];
  List<Transaction> transactionList = [];
  Balance balanceValue = const Balance();
  PaymentMethodInfo paymentValue = const PaymentMethodInfo();
  List<Subscription> subscriptionList = [];
  List<StatsSeries> statsList = [];
  final statsCalls = <({StatsPeriod period, DateTime start, DateTime end})>[];
  List<int> availableIds = [];
  Map<int, List<OfferEligibility>> eligibility = {};
  Object? eligibilityError;
  Quote quoteValue = const Quote(initialPrice: 100, finalPrice: 100);
  final quotes = <({int offerId, int badgeId})>[];
  Uint8List billBytes = Uint8List.fromList('%PDF-1.4'.codeUnits);
  int billCalls = 0;

  /// The answer of each process; records the requests.
  WriteResult<ProcessResult> Function(ProcessRequest request) onProcess = (_) =>
      const WriteOk(ProcessResult());
  final processes = <ProcessRequest>[];
  WriteResult<CheckoutSession> checkoutResult = const WriteOk(
    CheckoutSession(
      id: 'chk-1',
      redirectUrl: 'https://payment.direct.worldline-solutions.com/hostedcheckout/x',
    ),
  );
  final checkouts = <String>[];

  @override
  Future<List<Trip>> trips({
    Set<TripStatus> statuses = TripStatus.history,
    int? page,
    int? size,
  }) async {
    tripPageCalls.add(page);
    if (tripGate != null) await tripGate;
    final error = tripErrors[page ?? 0];
    if (error != null) throw error;
    return tripPages[page ?? 0] ?? const [];
  }

  @override
  Future<List<Sale>> sales({
    SaleInfoType? infoType,
    Set<TransactionNature> natures = const {},
    DateTime? after,
    Set<PaymentStatus> statuses = const {},
    Direction? direction,
  }) async => infoType == SaleInfoType.period ? periodSales : tripSales;

  @override
  Future<List<Transaction>> transactions({bool showRegulationId = true}) async => transactionList;

  @override
  Future<Uint8List> transactionBill(String transactionId) async {
    billCalls++;
    return billBytes;
  }

  @override
  Future<WriteResult<EncodedDocument>> periodReceipt(
    String subscriptionId,
    String periodId,
  ) async => const WriteOk(EncodedDocument(content: 'JVBERi0xLjQ='));

  @override
  Future<Balance> balance() async => balanceValue;

  @override
  Future<PaymentMethodInfo> paymentMethod() async => paymentValue;

  @override
  Future<Account> account() async => const Account(id: 'acc-1', birthDate: '1990-01-01');

  @override
  Future<List<Subscription>> subscriptions({
    Set<PeriodFilter> periods = const {},
    Set<PlanType> types = const {},
    bool? isLocked,
    Set<SubscriptionStatus> excludeStatuses = const {},
    bool newestFirst = false,
  }) async => subscriptionList;

  @override
  Future<List<StatsSeries>> stats({
    required StatsPeriod period,
    required DateTime start,
    required DateTime end,
    Set<StatsType> types = const {},
  }) async {
    statsCalls.add((period: period, start: start, end: end));
    return statsList;
  }

  @override
  Future<List<int>> availableOfferIds({Set<Platform> platforms = const {}}) async => availableIds;

  @override
  Future<List<OfferEligibility>> offerGroupEligibility(int groupId) async {
    if (eligibilityError != null) throw eligibilityError!;
    return eligibility[groupId] ?? const [];
  }

  @override
  Future<WriteResult<Quote>> quote({
    required int offerId,
    required int badgeId,
    required QuoteRequest request,
  }) async {
    quotes.add((offerId: offerId, badgeId: badgeId));
    return WriteOk(quoteValue);
  }

  @override
  Future<WriteResult<ProcessResult>> runProcess(ProcessRequest request) async {
    processes.add(request);
    return onProcess(request);
  }

  @override
  Future<WriteResult<CheckoutSession>> openCheckout(CheckoutRequest request) async {
    checkouts.add(request.returnUrl);
    return checkoutResult;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

/// A [ContractContentApi] with a small Toulouse-like catalogue.
class FakeContentApi implements ContractContentApi {
  FakeContentApi({List<Offer>? offers, List<OfferGroup>? groups, this.offersError})
    : offerList = offers ?? testOffers,
      groupList = groups ?? testGroups;

  @override
  String get contract => 'toulouse';

  final List<Offer> offerList;
  final List<OfferGroup> groupList;
  final Object? offersError;
  int offerCalls = 0;

  @override
  Future<List<Offer>> offers() async {
    offerCalls++;
    if (offersError != null) throw offersError!;
    return offerList;
  }

  @override
  Future<List<OfferGroup>> offerGroups({Platform? platform = Platform.mobile}) async => groupList;

  @override
  Future<Cgau> validCgau({CgauType type = CgauType.vls}) async =>
      const Cgau(version: '6.1', isValid: true);

  @override
  Future<EncodedDocument> validCgauFile({CgauType type = CgauType.vls}) async =>
      const EncodedDocument(content: 'JVBERi0xLjQ=');

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

const ticketOfferId = 1100801;
const yearlyOfferId = 1100201;

final testOffers = [
  const Offer(
    id: ticketOfferId,
    title: 'Liberté 1 trajet',
    shortDescription: '<p>Usage occasionnel, sans engagement.</p>',
    type: PlanType.ct,
    price: 100,
    duration: 1,
    paymentFrequency: PaymentFrequency.immediate,
    platforms: [Platform.mobile, Platform.web],
    badges: [Badge(id: 1100401, type: BadgeType.external)],
    nbTickets: 1,
  ),
  const Offer(
    id: yearlyOfferId,
    title: 'Au quotidien Essentiel',
    shortDescription: '<p>30 premières minutes gratuites.</p>',
    type: PlanType.lt,
    price: 175,
    paymentFrequency: PaymentFrequency.monthly,
    platforms: [Platform.mobile],
    badges: [Badge(id: 1100201, type: BadgeType.owner)],
  ),
];

const testGroups = [
  OfferGroup(id: 1, title: 'Au quotidien', offerIds: [yearlyOfferId], position: 1),
  OfferGroup(id: 2, title: "À l'occasion", offerIds: [ticketOfferId], position: 2),
];

/// A session controller with a fixed starting session, signed out on
/// demand.
class TestSession extends SessionController {
  TestSession([this.initial = const SignedIn(contract: 'toulouse', accountId: 'acc-1')]);

  final Session initial;

  @override
  Session build() => initial;

  @override
  Future<void> signOut() async => state = const SignedOut();
}

final testContract = Contract.fromJson({
  'id': 1,
  'name': 'toulouse',
  'commercialName': 'vélôToulouse',
  'url': 'https://www.velo.toulouse.fr/',
  'currency': 'EUR',
  'features': [
    {
      'name': 'amount.cb.authorization.to.ask',
      'active': true,
      'parameter': {'value': '15000'},
    },
  ],
});

/// The seams of `testOverrides()`, with the disk cache and preferences of
/// the test.
List<Override> seamOverrides({required MemoryDiskCache cache, KeyValueStore? prefs}) => [
  appEnvironmentProvider.overrideWithValue(testEnvironment()),
  preferencesProvider.overrideWithValue(prefs ?? MemoryKeyValueStore()),
  secretStoreProvider.overrideWithValue(MemorySecretStore()),
  locationSourceProvider.overrideWithValue(FakeLocationSource()),
  stationsApiProvider.overrideWithValue(FakeStationsApi()),
  diskCacheProvider.overrideWithValue(cache),
];

/// Overrides for an account-scoped test. [signedIn] false starts signed out.
List<Override> activityOverrides({
  FakeAccountApi? api,
  FakeContentApi? content,
  TestSession? session,
  bool signedIn = true,
}) {
  final account = api ?? FakeAccountApi();
  return [
    sessionControllerProvider.overrideWith(
      () =>
          session ??
          TestSession(
            signedIn ? const SignedIn(contract: 'toulouse', accountId: 'acc-1') : const SignedOut(),
          ),
    ),
    accountApiProvider.overrideWith(
      (ref) => ref.watch(accountKeyProvider) == null ? null : account,
    ),
    contractContentApiProvider.overrideWith((ref, _) => content ?? FakeContentApi()),
    currentContractProvider.overrideWithValue(testContract),
  ];
}

AppFailure offline() => AppFailure(FailureKind.offline, operation: 'test');
