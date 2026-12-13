// FakeSessionController exposes what the screens asked of it (sign-ins,
// sign-outs) and the refusal to throw; tests read and set them directly.
// ignore_for_file: riverpod_lint/avoid_public_notifier_properties

import 'package:biclou/core/error/failure.dart';
import 'package:biclou/data/account/account_api.dart';
import 'package:biclou/data/account/contract_content_api.dart';
import 'package:biclou/data/account/models/account.dart';
import 'package:biclou/data/account/models/cgau.dart';
import 'package:biclou/data/account/models/common.dart';
import 'package:biclou/data/account/models/content.dart';
import 'package:biclou/data/account/models/document.dart';
import 'package:biclou/data/account/models/offer.dart';
import 'package:biclou/data/account/models/payment.dart';
import 'package:biclou/data/account/models/process.dart';
import 'package:biclou/data/account/models/rewards.dart';
import 'package:biclou/data/account/models/subscription.dart';
import 'package:biclou/data/account/models/support.dart';
import 'package:biclou/data/api/api_client.dart';
import 'package:biclou/data/auth/keycloak_client.dart';
import 'package:biclou/data/contract/contract.dart';
import 'package:biclou/features/login/sign_out.dart';
import 'package:biclou/state/account.dart';
import 'package:biclou/state/services.dart';
import 'package:biclou/state/session.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

/// An [AccountApi] answering canned values and recording the calls.
/// Members a test does not set throw through [noSuchMethod].
class FakeAccountApi implements AccountApi {
  FakeAccountApi({
    this.profile = const Account(
      id: 'acc-1',
      firstName: 'Ana',
      lastName: 'Martin',
      email: 'ana@example.org',
    ),
    this.points = const RewardsBalance(balance: 20),
    this.subscriptionList = const [],
  });

  @override
  String get contract => 'toulouse';

  @override
  String get accountId => 'acc-1';

  Account profile;

  /// The points balance (`AccountApi.balance` is the money balance).
  RewardsBalance points;
  List<Subscription> subscriptionList;

  /// Pages of the points history, by index.
  List<ApiPage<RewardMovement>> historyPages = [const ApiPage(items: [])];

  /// When set, the next writes answer this instead of succeeding.
  WriteResult<Account>? updateResult;
  WriteResult<RewardsBalance>? autoSpendResult;
  WriteResult<void>? bookmarkResult;
  WriteResult<PromocodeReward>? promocodeResult;
  WriteResult<void>? supportResult;

  /// Thrown by [account] when set.
  AppFailure? accountError;

  final calls = <String>[];
  final patches = <AccountPatch>[];
  final messages = <SupportMessage>[];

  @override
  Future<Account> account() async {
    calls.add('account');
    if (accountError != null) throw accountError!;
    return profile;
  }

  @override
  Future<WriteResult<Account>> updateAccount(AccountPatch patch) async {
    calls.add('updateAccount');
    patches.add(patch);
    return updateResult ?? WriteOk(profile);
  }

  @override
  Future<List<int>> stationBookmarks() async => profile.stationBookmarks;

  @override
  Future<WriteResult<void>> addStationBookmark(int stationNumber) async {
    calls.add('bookmark.add $stationNumber');
    return bookmarkResult ?? const WriteOk(null);
  }

  @override
  Future<WriteResult<void>> removeStationBookmark(int stationNumber) async {
    calls.add('bookmark.remove $stationNumber');
    return bookmarkResult ?? const WriteOk(null);
  }

  @override
  Future<RewardsBalance> rewards() async {
    calls.add('rewards');
    return points;
  }

  /// The payment method on file: none by default.
  PaymentMethodInfo card = const PaymentMethodInfo();

  @override
  Future<PaymentMethodInfo> paymentMethod() async {
    calls.add('payment');
    return card;
  }

  @override
  Future<WriteResult<RewardsBalance>> setAutoSpend(bool autoSpend) async {
    calls.add('autoSpend $autoSpend');
    return autoSpendResult ??
        WriteOk(RewardsBalance(balance: points.balance, autoSpend: autoSpend, total: points.total));
  }

  @override
  Future<ApiPage<RewardMovement>> rewardsHistory({int page = 0}) async {
    calls.add('history $page');
    return page < historyPages.length ? historyPages[page] : ApiPage(items: const [], number: page);
  }

  @override
  Future<WriteResult<PromocodeReward>> consumePromocode() async {
    calls.add('promocode');
    return promocodeResult ??
        const WriteOk(
          PromocodeReward(
            promoCode: 'AMI-4242',
            offerId: 579060,
            badgeId: 7,
            badgeType: 'QR',
            rewardsSpent: 50,
          ),
        );
  }

  final processes = <ProcessRequest>[];

  @override
  Future<WriteResult<ProcessResult>> runProcess(ProcessRequest request) async {
    calls.add('process ${request.type.name}');
    processes.add(request);
    return const WriteOk(ProcessResult());
  }

  @override
  Future<List<Subscription>> subscriptions({
    Set<PeriodFilter> periods = const {},
    Set<PlanType> types = const {},
    bool? isLocked,
    Set<SubscriptionStatus> excludeStatuses = const {},
    bool newestFirst = false,
  }) async {
    calls.add('subscriptions');
    return subscriptionList;
  }

  @override
  Future<WriteResult<void>> sendSupportMessage(SupportMessage message) async {
    calls.add('support');
    messages.add(message);
    return supportResult ?? const WriteOk(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A [ContractContentApi] answering canned values.
class FakeContentApi implements ContractContentApi {
  FakeContentApi({this.config = const RewardsConfiguration([]), this.faqsByTopic = const {}});

  @override
  String get contract => 'toulouse';

  RewardsConfiguration config;
  Map<FaqTopic, List<Faq>> faqsByTopic;
  Map<int, Offer> offersById = {};
  Cgau terms = const Cgau(version: '6.1', type: CgauType.vls, isValid: true);
  final calls = <String>[];

  @override
  Future<RewardsConfiguration> rewardsConfiguration() async {
    calls.add('rewards.configurations');
    return config;
  }

  @override
  Future<List<Faq>> faqs(FaqTopic topic, {String language = 'fr'}) async {
    calls.add('faqs ${topic.api}');
    return faqsByTopic[topic] ?? const [];
  }

  @override
  Future<Offer> offer(int offerId) async {
    calls.add('offer $offerId');
    final o = offersById[offerId];
    if (o == null) throw AppFailure(FailureKind.notFound, operation: 'offer');
    return o;
  }

  @override
  Future<Cgau> validCgau({CgauType type = CgauType.vls}) async => terms;

  @override
  Future<EncodedDocument> validCgauFile({CgauType type = CgauType.vls}) async =>
      const EncodedDocument(content: 'JVBERi0=', filename: 'cgau.pdf', mimeType: 'application/pdf');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// The session fixed to [session]; sign-in calls are recorded or refused.
class FakeSessionController extends SessionController {
  FakeSessionController([this.initial = const SignedIn(contract: 'toulouse', accountId: 'acc-1')]);

  final Session initial;

  /// Thrown by [signInWithCode] when set; else the session becomes signed in.
  Object? signInError;
  final codeLogins = <({String email, String code})>[];
  int signOuts = 0;

  @override
  Session build() => initial;

  @override
  Future<void> signInWithCode({
    required Contract contract,
    required String email,
    required String code,
  }) async {
    codeLogins.add((email: email, code: code));
    if (signInError != null) throw signInError!;
    state = SignedIn(contract: contract.name, accountId: 'acc-1', email: email);
  }

  @override
  Future<void> completeWebLogin(AuthorizationRequest request, Uri redirect) async {
    state = SignedIn(contract: request.contract, accountId: 'acc-1');
  }

  @override
  Future<void> signOut() async {
    signOuts++;
    state = const SignedOut();
  }
}

/// Overrides for an account-scoped test: the session, the account API and
/// the contract content.
/// Counts what [WebLoginCookies.clear] would forget.
class FakeWebLoginCookies implements WebLoginCookies {
  int clears = 0;

  @override
  Future<void> clear() async => clears++;
}

List<Override> accountOverrides({
  FakeAccountApi? api,
  FakeContentApi? content,
  FakeSessionController? session,
  FakeWebLoginCookies? cookies,
}) => [
  sessionControllerProvider.overrideWith(() => session ?? FakeSessionController()),
  webLoginCookiesProvider.overrideWithValue(cookies ?? FakeWebLoginCookies()),
  accountApiProvider.overrideWith((ref) {
    final key = ref.watch(accountKeyProvider);
    return key == null ? null : api ?? FakeAccountApi();
  }),
  if (content != null) contractContentApiProvider.overrideWith((ref, _) => content),
];

/// A contract of the tests: accounts enabled unless [accounts] is false.
Contract testContract({
  String name = 'toulouse',
  String commercialName = 'vélôToulouse',
  bool accounts = true,
  Map<String, String> features = const {},
}) => Contract.fromJson({
  'id': 1,
  'name': name,
  'commercialName': commercialName,
  'url': 'https://www.velo.toulouse.fr/',
  'features': [
    for (final e in {if (accounts) 'keycloak.enabled': 'true', ...features}.entries)
      {
        'name': e.key,
        'active': true,
        'parameter': {'name': e.key, 'value': e.value},
      },
  ],
});
