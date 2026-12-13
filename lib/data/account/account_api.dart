import 'dart:typed_data';

import 'package:dio/dio.dart' show DioMediaType, FormData, MultipartFile;

import '../../core/error/error_codes.dart';
import '../../core/error/failure.dart';
import '../../core/json.dart';
import '../../core/log/log.dart';
import '../api/api_client.dart';
import '../api/media_types.dart';
import 'models/account.dart';
import 'models/booking.dart';
import 'models/common.dart';
import 'models/document.dart';
import 'models/offer.dart';
import 'models/payment.dart';
import 'models/process.dart';
import 'models/rewards.dart';
import 'models/stats.dart';
import 'models/subscription.dart';
import 'models/support.dart';
import 'models/trip.dart';

/// Every account endpoint the app uses, under
/// `/contracts/{contract}/accounts/{accountId}` (docs/api.md §5.5 to §5.12).
///
/// Plain Dart over [ApiClient]: reads throw an [AppFailure], writes return
/// a [WriteResult] that says whether a failure is certain. Empty results
/// the API reports as `404` (stats, rewards of a new account) come back as
/// empty values.
///
/// Not `final`: tests and the app substitute fakes with `implements`.
/// Contract-level content (offers, rewards rules, terms) lives in
/// `ContractContentApi`.
class AccountApi {
  AccountApi(this._client, {required this.contract, required this.accountId});

  final ApiClient _client;

  /// Contract name, `toulouse`.
  final String contract;

  /// Account UUID, from [resolveAccountId].
  final String accountId;

  String get _base =>
      '/contracts/${Uri.encodeComponent(contract)}/accounts/${Uri.encodeComponent(accountId)}';

  static String _seg(Object v) => Uri.encodeComponent('$v');

  /// The account UUID of [email], `GET /accounts/{email}/id`, which answers
  /// a JSON string (docs/api.md §2.3). Needs the identity token. A value
  /// without `@` is refused with `400 accounts.exception.invalid.path.param`.
  static Future<String> resolveAccountId(ApiClient client, String contract, String email) =>
      client.read(
        '/contracts/${_seg(contract)}/accounts/${_seg(email.trim())}/id',
        accept: MediaType.json,
        auth: Auth.account,
        op: 'accountId',
        parse: (json) {
          final id = json is String ? json.trim() : null;
          if (id == null || id.isEmpty || id == 'null') {
            throw const FormatException('account id: expected a JSON string');
          }
          return id;
        },
      );

  // ---------------------------------------------------------------------
  // Profile (docs/api.md §5.5)

  /// The profile, `GET /accounts/{id}`.
  Future<Account> account() => _client.read(
    _base,
    accept: MediaType.account,
    auth: Auth.account,
    op: 'account',
    parse: (json) => Account.fromJson(requireObject(json, 'account')),
  );

  /// `PATCH /accounts/{id}` with the fields set in [patch]; answers the
  /// updated profile. The official app declares only the `Content-Type`.
  Future<WriteResult<Account>> updateAccount(AccountPatch patch) => _client.write(
    'PATCH',
    _base,
    body: patch.toJson(),
    contentType: MediaType.account,
    accept: MediaType.any,
    idempotent: true,
    op: 'account.update',
    parse: (json) => Account.fromJson(requireObject(json, 'account')),
  );

  /// Whether the account still exists: `GET /accounts/{id}` read back after
  /// a deletion whose answer was lost (docs/api.md §6.6). With an access
  /// token still valid, the profile answers while the account exists and
  /// Tomcat's 403 page once it is deleted (DC §6.5). That page is the
  /// answer: the identity is not renewed, since Keycloak refuses the
  /// session of a deleted account and a silent login would only blur it.
  /// Throws on any other outcome.
  Future<bool> accountExists() async {
    try {
      await _client.read(
        _base,
        accept: MediaType.account,
        auth: Auth.account,
        op: 'account.exists',
        renewIdentity: false,
        parse: (json) => requireObject(json, 'account'),
      );
      return true;
    } on AppFailure catch (f) {
      // The page carries no code; a coded 403 is another refusal.
      if (f.status == 403 && f.kind == FailureKind.sessionExpired && f.code == null) return false;
      rethrow;
    }
  }

  /// `GET /accounts/{id}/alerts`.
  Future<List<AccountAlert>> alerts() => _client.read(
    '$_base/alerts',
    accept: MediaType.account,
    auth: Auth.account,
    op: 'alerts',
    parse: (json) => parseList(json, AccountAlert.fromJson, 'alert'),
  );

  /// `GET /accounts/{id}/cgau`: which terms the account accepted.
  Future<AccountCgauState> cgauState() => _client.read(
    '$_base/cgau',
    accept: MediaType.account,
    auth: Auth.account,
    op: 'account.cgau',
    parse: (json) => AccountCgauState.fromJson(requireObject(json, 'account cgau')),
  );

  // ---------------------------------------------------------------------
  // Station bookmarks (docs/api.md §5.5)

  /// Favourite station numbers. No endpoint lists them alone: they are the
  /// `stations` of the profile.
  Future<List<int>> stationBookmarks() async => (await account()).stationBookmarks;

  /// `POST /accounts/{id}/stationbookmarks/{n}` with `{}`, answers the
  /// station number. The Toulouse website's request: path, body, and the
  /// account type in `Accept` and `Content-Type` (CAP,
  /// `chunk-L34FY4KI.js`). `Content-Type: application/json` answered 500 on
  /// two Toulouse accounts, the account type 200 (docs/api.md §10.1 point
  /// 22).
  Future<WriteResult<void>> addStationBookmark(int stationNumber) => _client.write(
    'POST',
    '$_base/stationbookmarks/$stationNumber',
    body: const <String, Object?>{},
    contentType: MediaType.account,
    accept: MediaType.account,
    idempotent: true,
    op: 'bookmark.add',
    parse: (_) {},
  );

  /// `DELETE /accounts/{id}/stationbookmarks/{n}`, answers `204`; the same
  /// request with `Content-Type: application/json` answered 500.
  Future<WriteResult<void>> removeStationBookmark(int stationNumber) => _client.write(
    'DELETE',
    '$_base/stationbookmarks/$stationNumber',
    contentType: MediaType.account,
    accept: MediaType.account,
    idempotent: true,
    op: 'bookmark.remove',
    parse: (_) {},
  );

  // ---------------------------------------------------------------------
  // Subscriptions (docs/api.md §5.6)

  /// `GET /accounts/{id}/subscriptions`. Without [periods] the API returns
  /// only current subscriptions. [types] goes out as repeated `typeList`
  /// (the Android form), [excludeStatuses] as repeated `noStatus`.
  Future<List<Subscription>> subscriptions({
    Set<PeriodFilter> periods = const {},
    Set<PlanType> types = const {},
    bool? isLocked,
    Set<SubscriptionStatus> excludeStatuses = const {},
    bool newestFirst = false,
  }) => _client.read(
    '$_base/subscriptions',
    query: {
      if (periods.isNotEmpty) 'periods': [for (final p in periods) p.api].join(','),
      if (types.isNotEmpty) 'typeList': [for (final t in types) t.api],
      if (excludeStatuses.isNotEmpty) 'noStatus': [for (final s in excludeStatuses) s.api],
      'isLocked': ?isLocked,
      if (newestFirst) 'sort': 'DESC',
    },
    accept: MediaType.subscription,
    auth: Auth.account,
    op: 'subscriptions',
    parse: (json) => parseList(json, Subscription.fromJson, 'subscription'),
  );

  /// The subscriptions an unlock or a booking can use:
  /// `?periods=CURRENT&isLocked=false`, kept when of a [rideTypes] type and
  /// [Subscription.isUsable] (docs/api.md §6.1 step 3).
  ///
  /// The Android app also sends `typeList=ST&typeList=LT`, which would drop
  /// the `CT` tickets of Toulouse. Hypothesis (docs/api.md §10.1 point 5):
  /// a ticket bought at Toulouse creates a `CT` subscription that unlocks.
  /// The types are filtered here rather than with a `typeList=CT` the
  /// server was never seen to accept.
  Future<List<Subscription>> usableSubscriptions() async {
    final all = await subscriptions(periods: const {PeriodFilter.current}, isLocked: false);
    return [
      for (final s in all)
        if (rideTypes.contains(s.type) && s.isUsable) s,
    ];
  }

  /// Subscription types that rent a bike: short term, long term, and the
  /// `CT` tickets ("ShortTermV1" in the web bundle).
  static const rideTypes = {PlanType.st, PlanType.lt, PlanType.ct};

  /// `GET /accounts/{id}/subscriptions/{subId}`.
  Future<Subscription> subscription(String subscriptionId) => _client.read(
    '$_base/subscriptions/${_seg(subscriptionId)}',
    accept: MediaType.subscription,
    auth: Auth.account,
    op: 'subscription',
    parse: (json) => Subscription.fromJson(requireObject(json, 'subscription')),
  );

  /// `GET /accounts/{id}/subscriptions/{subId}/statuses`.
  Future<List<SubscriptionStatusEntry>> subscriptionStatuses(String subscriptionId) => _client.read(
    '$_base/subscriptions/${_seg(subscriptionId)}/statuses',
    accept: MediaType.subscription,
    auth: Auth.account,
    op: 'subscription.statuses',
    parse: (json) => parseList(json, SubscriptionStatusEntry.fromJson, 'subscription status'),
  );

  /// The PDF receipt of a period, `POST .../periods/{periodId}/reports`
  /// without a body; with `Accept: application/json` the PDF comes as a
  /// base64 envelope (docs/api.md §5.6). Changes nothing on the server.
  Future<WriteResult<EncodedDocument>> periodReceipt(String subscriptionId, String periodId) =>
      _client.write(
        'POST',
        '$_base/subscriptions/${_seg(subscriptionId)}/periods/${_seg(periodId)}/reports',
        accept: MediaType.json,
        idempotent: true,
        op: 'receipt',
        parse: (json) => EncodedDocument.fromJson(requireObject(json, 'receipt')),
      );

  // ---------------------------------------------------------------------
  // Trips (docs/api.md §5.7)

  /// `GET /accounts/{id}/trips/ongoing`, `[]` when riding nothing.
  Future<List<OngoingTrip>> ongoingTrips() => _client.read(
    '$_base/trips/ongoing',
    accept: MediaType.trip,
    auth: Auth.account,
    op: 'trips.ongoing',
    parse: (json) => parseList(json, OngoingTrip.fromJson, 'ongoing trip'),
  );

  /// One page of `GET /accounts/{id}/trips`, newest first. [statuses] goes
  /// out as repeated `status` (the official history filter by default).
  /// The answer is a bare array; `page` and `size` are the parameters
  /// velov-plus sends, and the server may ignore them (see [tripHistory]).
  Future<List<Trip>> trips({Set<TripStatus> statuses = TripStatus.history, int? page, int? size}) =>
      _client.read(
        '$_base/trips',
        query: {
          if (statuses.isNotEmpty) 'status': [for (final s in statuses) s.api],
          'page': ?page,
          'size': ?size,
        },
        accept: MediaType.trip,
        auth: Auth.account,
        op: 'trips',
        parse: (json) => parseList(json, Trip.fromJson, 'trip'),
      );

  /// The whole trip history, page by page. Stops at an empty page, at a
  /// page that brings no new trip (a server that ignores `page`), or after
  /// [maxPages], in which case the history is marked incomplete.
  Future<TripHistory> tripHistory({
    Set<TripStatus> statuses = TripStatus.history,
    int pageSize = 100,
    int maxPages = 50,
  }) async {
    final seen = <String>{};
    final out = <Trip>[];
    for (var page = 0; page < maxPages; page++) {
      final batch = await trips(statuses: statuses, page: page, size: pageSize);
      final fresh = [
        for (final t in batch)
          if (seen.add(t.id)) t,
      ];
      out.addAll(fresh);
      if (batch.isEmpty || fresh.isEmpty || batch.length < pageSize) {
        return TripHistory(trips: out, complete: true);
      }
    }
    log.w('account', 'trip history stopped at the page limit', data: {'pages': maxPages});
    return TripHistory(trips: out, complete: false);
  }

  /// Unlocks a bike: `POST .../subscriptions/{subId}/trips` (docs/api.md §6.1).
  ///
  /// Succeeds only with `transactionState: OK`. `ABORT`, `NOK` and
  /// `NOT_CONNECTED` are certain failures; `TIME_OUT` and any other state
  /// leave the outcome uncertain, to be settled by reading
  /// [ongoingTrips] (the dock may release late). Never retried.
  Future<WriteResult<ReleaseState>> unlock(String subscriptionId, UnlockRequest request) async {
    final raw = await _client.write<ReleaseState>(
      'POST',
      '$_base/subscriptions/${_seg(subscriptionId)}/trips',
      body: request.toJson(),
      contentType: MediaType.trip,
      accept: MediaType.trip,
      op: 'unlock',
      parse: (json) => ReleaseState.fromApi(requireObject(json, 'unlock').str('transactionState')),
    );
    return classifyUnlock(raw);
  }

  /// Turns a `200` whose `transactionState` is not `OK` into a failure,
  /// certain or not (docs/api.md §6.1). Other outcomes pass through.
  static WriteResult<ReleaseState> classifyUnlock(WriteResult<ReleaseState> raw) {
    if (raw is! WriteOk<ReleaseState>) return raw;
    final state = raw.value;
    if (state == ReleaseState.ok) return raw;
    final code = 'transactionState.${state == ReleaseState.unknown ? 'missing' : state.api}';
    final certain = state.isCertainFailure;
    final failure = AppFailure(
      certain ? FailureKind.business : FailureKind.uncertain,
      code: code,
      status: 200,
      operation: 'unlock',
    );
    log.failure('account', failure, 'unlock answered ${state.api}');
    return WriteFailed(failure, certain: certain);
  }

  /// Rates the bike of a finished trip: `POST .../trips/{tripId}/rate`,
  /// echoed back (docs/api.md §6.4). Once per trip, within 3 hours.
  Future<WriteResult<TripRating>> rateTrip(String tripId, TripRating rating) => _client.write(
    'POST',
    '$_base/trips/${_seg(tripId)}/rate',
    body: rating.toJson(),
    contentType: MediaType.trip,
    accept: MediaType.any,
    op: 'trip.rate',
    parse: (json) => json is Map ? TripRating.fromJson(json.cast<String, Object?>()) : rating,
  );

  /// `GET /accounts/{id}/stats` between [start] and [end] (sent in UTC),
  /// bucketed by [period]. No trip in the range answers
  /// `404 stats.exception.stats.not.found`, returned here as `[]`.
  Future<List<StatsSeries>> stats({
    required StatsPeriod period,
    required DateTime start,
    required DateTime end,
    Set<StatsType> types = const {
      StatsType.tripsCounts,
      StatsType.tripsDurations,
      StatsType.tripsRewards,
    },
  }) => _emptyOn404(
    ApiError.statsNotFound,
    () => _client.read(
      '$_base/stats',
      query: {
        'startDate': formatApiDateTime(start),
        'endDate': formatApiDateTime(end),
        'period': period.api,
        if (types.isNotEmpty) 'statsType': [for (final t in types) t.api],
      },
      accept: MediaType.stats,
      auth: Auth.account,
      op: 'stats',
      parse: (json) => parseList(json, StatsSeries.fromJson, 'stats series'),
    ),
    const [],
  );

  // ---------------------------------------------------------------------
  // Bookings (docs/api.md §5.10)

  /// `GET /accounts/{id}/bookings`. A `null` body reads as no booking.
  Future<List<Booking>> bookings() => _client.read(
    '$_base/bookings',
    accept: MediaType.any,
    auth: Auth.account,
    op: 'bookings',
    parse: (json) => parseList(json, Booking.fromJson, 'booking'),
  );

  /// Books a docked bike for 15 minutes, for the points of `BIKE_BOOKING`:
  /// `POST /accounts/{id}/bookings` (docs/api.md §6.2). One at a time; no
  /// cancel endpoint. A 2xx whose answer is not this bike's booking is
  /// reported as uncertain.
  Future<WriteResult<Booking>> book(BookingRequest request) async {
    final raw = await _client.write<Booking>(
      'POST',
      '$_base/bookings',
      body: request.toJson(),
      contentType: MediaType.json,
      accept: MediaType.any,
      op: 'booking',
      parse: (json) => Booking.fromJson(requireObject(json, 'booking')),
    );
    if (raw case WriteOk<Booking>(:final value) when value.bikeId != request.bikeId) {
      final failure = AppFailure(
        FailureKind.uncertain,
        code: 'booking.unconfirmed',
        status: 200,
        operation: 'booking',
      );
      log.failure('account', failure, 'booking answer does not match the request');
      return WriteFailed(failure, certain: false);
    }
    return raw;
  }

  // ---------------------------------------------------------------------
  // Rewards (docs/api.md §5.9)

  /// `GET /accounts/{id}/rewards`; a new account's `404` is
  /// [RewardsBalance.empty].
  Future<RewardsBalance> rewards() => _emptyOn404(
    ApiError.rewardsAccountNotFound,
    () => _client.read(
      '$_base/rewards',
      accept: MediaType.rewards,
      auth: Auth.account,
      op: 'rewards',
      parse: (json) => RewardsBalance.fromJson(requireObject(json, 'rewards')),
    ),
    RewardsBalance.empty,
  );

  /// `PATCH /accounts/{id}/rewards {"autoSpend": ...}`, answers the balance.
  Future<WriteResult<RewardsBalance>> setAutoSpend(bool autoSpend) => _client.write(
    'PATCH',
    '$_base/rewards',
    body: {'autoSpend': autoSpend},
    contentType: MediaType.rewards,
    accept: MediaType.any,
    idempotent: true,
    op: 'rewards.autoSpend',
    parse: (json) => RewardsBalance.fromJson(requireObject(json, 'rewards')),
  );

  /// One page (200 movements) of `GET /accounts/{id}/rewards/history`,
  /// newest first. A new account's `404` is an empty last page.
  Future<ApiPage<RewardMovement>> rewardsHistory({int page = 0}) => _emptyOn404(
    ApiError.rewardsAccountNotFound,
    () => _client.read(
      '$_base/rewards/history',
      query: {'page': page},
      accept: MediaType.rewards,
      auth: Auth.account,
      op: 'rewards.history',
      parse: (json) => ApiPage.fromJson(json, RewardMovement.fromJson, 'rewards movement'),
    ),
    ApiPage<RewardMovement>(items: const [], number: page),
  );

  /// Spends the `PROMOCODE` points for an "Inviter un ami" ticket:
  /// `POST .../rewards/consume/promocode` (docs/api.md §5.9). **The points are
  /// debited here**; the ticket is then bought with
  /// [ProcessRequest.shortTermSubscription] and the values returned.
  Future<WriteResult<PromocodeReward>> consumePromocode() => _client.write(
    'POST',
    '$_base/rewards/consume/promocode',
    accept: MediaType.rewards,
    op: 'rewards.promocode',
    parse: (json) => PromocodeReward.fromJson(requireObject(json, 'promocode')),
  );

  // ---------------------------------------------------------------------
  // Payment (docs/api.md §5.8)

  /// `GET /accounts/{id}/payment`: the registered payment method.
  Future<PaymentMethodInfo> paymentMethod() => _client.read(
    '$_base/payment',
    accept: MediaType.payment,
    auth: Auth.account,
    op: 'payment',
    parse: (json) => PaymentMethodInfo.fromJson(requireObject(json, 'payment')),
  );

  /// `GET /accounts/{id}/balance`.
  Future<Balance> balance() => _client.read(
    '$_base/balance',
    accept: MediaType.balance,
    auth: Auth.account,
    op: 'balance',
    parse: (json) => Balance.fromJson(requireObject(json, 'balance')),
  );

  /// `GET /accounts/{id}/transactions`, with `showRegulationId=true` as the
  /// app's payments screen sends it.
  Future<List<Transaction>> transactions({bool showRegulationId = true}) => _client.read(
    '$_base/transactions',
    query: {if (showRegulationId) 'showRegulationId': true},
    accept: MediaType.transaction,
    auth: Auth.account,
    op: 'transactions',
    parse: (json) => parseList(json, Transaction.fromJson, 'transaction'),
  );

  /// `GET /accounts/{id}/transactions/{txId}`, with its sale lines.
  Future<Transaction> transaction(String transactionId) => _client.read(
    '$_base/transactions/${_seg(transactionId)}',
    accept: MediaType.transaction,
    auth: Auth.account,
    op: 'transaction',
    parse: (json) => Transaction.fromJson(requireObject(json, 'transaction')),
  );

  /// The PDF bill of a charge, `GET .../transactions/{txId}/bill`. The
  /// official clients send `Content-Type: vnd.transaction.v1` and no
  /// versioned `Accept`; `Accept: application/pdf` answers `406`. Never
  /// captured (docs/api.md §3.1, §5.8).
  Future<Uint8List> transactionBill(String transactionId) => _client.readBytes(
    '$_base/transactions/${_seg(transactionId)}/bill',
    accept: MediaType.any,
    contentType: MediaType.transaction,
    auth: Auth.account,
    op: 'transaction.bill',
  );

  /// `GET /accounts/{id}/sales` (docs/api.md §5.8, §6.6). The three requests of the
  /// app's help screens:
  /// - payment proofs: `infoType: trip, natures: {consumption},
  ///   statuses: {paid}, direction: debit`;
  /// - disputable trips: `infoType: trip, natures: {consumption}, after:
  ///   now - 6 months, statuses: {paid, toInvoice, toControl}`;
  /// - paid periods: `infoType: period, natures: {subscription},
  ///   statuses: {paid}`.
  ///
  /// [after] goes out in local wall time, as the official app sends it.
  Future<List<Sale>> sales({
    SaleInfoType? infoType,
    Set<TransactionNature> natures = const {},
    DateTime? after,
    Set<PaymentStatus> statuses = const {},
    Direction? direction,
  }) => _client.read(
    '$_base/sales',
    query: {
      if (infoType != null) 'infoType': infoType.api,
      if (natures.isNotEmpty) 'natures': [for (final n in natures) n.api],
      if (after != null) 'saleDateAfter': formatLocalDateTime(after),
      if (statuses.isNotEmpty) 'status': [for (final s in statuses) s.api],
      if (direction != null) 'direction': direction.api,
    },
    accept: MediaType.sale,
    auth: Auth.account,
    op: 'sales',
    parse: (json) => parseList(json, Sale.fromJson, 'sale'),
  );

  /// Opens a Worldline hosted page to register or change the card:
  /// `POST /accounts/{id}/pay/checkout` (docs/api.md §6.5). Confirm afterwards
  /// with [ProcessRequest.registerPaymentMethod] and the session id.
  Future<WriteResult<CheckoutSession>> openCheckout(CheckoutRequest request) => _client.write(
    'POST',
    '$_base/pay/checkout',
    body: request.toJson(),
    contentType: MediaType.pay,
    accept: MediaType.pay,
    op: 'checkout',
    parse: (json) => CheckoutSession.fromJson(requireObject(json, 'checkout')),
  );

  // ---------------------------------------------------------------------
  // Offers for this account (docs/api.md §5.5, §5.6)

  /// Ids of the offers the account may buy, `GET /accounts/{id}/offers`.
  Future<List<int>> availableOfferIds({Set<Platform> platforms = const {}}) => _client.read(
    '$_base/offers',
    query: {
      if (platforms.isNotEmpty) 'platform': [for (final p in platforms) p.api].join(','),
    },
    accept: MediaType.account,
    auth: Auth.account,
    op: 'offers.available',
    parse: (json) {
      if (json is! List) throw const FormatException('offer ids: expected a JSON array');
      return [
        for (final e in json)
          if (asInt(e is Map ? e['id'] ?? e['offerId'] : e) case final int id) id,
      ];
    },
  );

  /// Eligibility of each offer of a group,
  /// `GET /accounts/{id}/offerGroups/{g}/offers`.
  Future<List<OfferEligibility>> offerGroupEligibility(int groupId) => _client.read(
    '$_base/offerGroups/$groupId/offers',
    accept: MediaType.account,
    auth: Auth.account,
    op: 'offers.eligibility',
    parse: (json) => parseList(json, OfferEligibility.fromJson, 'offer eligibility'),
  );

  /// Price quote, `POST /offers/{o}/supplements/badges/{b}/packages`. A
  /// contract route (outside `/accounts`), sent with the identity as the
  /// iOS capture shows. Charges nothing (docs/api.md §5.6, §6.5).
  Future<WriteResult<Quote>> quote({
    required int offerId,
    required int badgeId,
    required QuoteRequest request,
  }) => _client.write(
    'POST',
    '/contracts/${_seg(contract)}/offers/$offerId/supplements/badges/$badgeId/packages',
    body: request.toJson(),
    contentType: MediaType.json,
    accept: MediaType.any,
    idempotent: true,
    op: 'quote',
    parse: (json) => Quote.fromJson(requireObject(json, 'quote')),
  );

  // ---------------------------------------------------------------------
  // Processes (docs/api.md §5.11)

  /// Runs a process, `POST /accounts/{id}/processes[?returns=...]`. The
  /// answer is `200` even when the process failed: check
  /// [ProcessResult.inError] (and [ProcessResult.failure]) and
  /// [ProcessResult.toResume].
  Future<WriteResult<ProcessResult>> runProcess(ProcessRequest request) {
    return _client.write(
      'POST',
      '$_base/processes',
      query: {if (request.returns.isNotEmpty) 'returns': request.returns},
      body: request.toJson(),
      contentType: MediaType.processes,
      accept: MediaType.processes,
      op: 'process.${request.type.api}',
      parse: (json) => ProcessResult.fromJson(requireObject(json, 'process')),
    );
  }

  // ---------------------------------------------------------------------
  // Customer service (docs/api.md §5.12)

  /// "J'ai besoin d'aide": `POST /accounts/{id}/mail`, multipart. The
  /// answer was never captured.
  Future<WriteResult<void>> sendSupportMessage(SupportMessage message) {
    final form = FormData()
      ..fields.add(MapEntry('complaintType', message.complaintType.api))
      ..fields.add(MapEntry('message', message.message));
    void field(String name, Object? value) {
      if (value != null && '$value'.isNotEmpty) form.fields.add(MapEntry(name, '$value'));
    }

    field('subscriptionId', message.subscriptionId);
    field('tripId', message.tripId);
    field('transactionId', message.transactionId);
    field('date', message.date == null ? null : formatApiDateTime(message.date!));
    field('amount', message.amount);
    field('status', message.status);
    for (final a in message.attachments) {
      form.files.add(
        MapEntry(
          'attachments',
          MultipartFile.fromBytes(
            a.bytes,
            filename: a.filename,
            contentType: DioMediaType.parse(a.contentType),
          ),
        ),
      );
    }
    return _client.write(
      'POST',
      '$_base/mail',
      body: form,
      accept: MediaType.multipart,
      op: 'support.mail',
      parse: (_) {},
    );
  }

  // ---------------------------------------------------------------------

  /// Runs [read]; a `404` carrying [empty]'s code yields [fallback].
  static Future<T> _emptyOn404<T>(ApiError empty, Future<T> Function() read, T fallback) async {
    try {
      return await read();
    } on AppFailure catch (f) {
      if (f.apiError == empty) return fallback;
      rethrow;
    }
  }
}
