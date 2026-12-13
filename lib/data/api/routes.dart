import 'package:meta/meta.dart';

import 'media_types.dart';

/// Which credentials a request carries.
enum Auth {
  /// Nothing (GBFS, public feeds).
  none,

  /// `Authorization: Taknv1 <client token>`.
  client,

  /// Client token plus `Identity: <Keycloak access token>`.
  account,
}

/// What a request carries after its headers.
enum BodyKind {
  /// Nothing. A `Content-Type` goes out only if the route names one.
  none,

  /// A JSON object or array the call gives.
  json,

  /// `{}`, written by the client itself.
  emptyObject,

  /// A multipart form the call gives; the transport writes its type and
  /// boundary.
  multipart,
}

/// Whether the live scan (`lib/data/api/live_scan.dart`) may send a route.
enum Scan {
  /// A read: sent as is.
  read,

  /// A write the scan sends and undoes, or that changes nothing (a receipt,
  /// a quote, a value set to what it already is).
  reversible,

  /// A write the scan does not send: an effect that cannot be undone
  /// (unlock, booking, points, purchase, message to the operator), or the
  /// client token routes, which every launch sends anyway. The client
  /// refuses it during the scan; its shape must be one an official client
  /// sends.
  never,
}

/// One request of the Cyclocity API, in the exact shape Biclou sends it.
///
/// Every request goes through a route of [Routes]: [ApiClient] takes nothing
/// else. `test/data/api/route_conformance_test.dart` checks each route
/// against the requests of the official clients (`tool/api_reference/`),
/// and a shape no official client sends against the live scan report. A
/// bodiless write sent with `Content-Type: application/json` answered 500 at
/// Toulouse (docs/api.md §10.1 point 22): this catalogue exists so that a
/// request shape is chosen once, next to its source, and checked.
final class ApiRoute {
  const ApiRoute._(
    this.name,
    this.method,
    this.template, {
    required this.accept,
    required this.source,
    this.contentType,
    this.body = BodyKind.none,
    this.auth = Auth.client,
    this.idempotent = false,
    this.scan = Scan.read,
  });

  /// A route outside the catalogue, for the tests of the transport itself.
  @visibleForTesting
  const ApiRoute.forTest(
    this.method,
    this.template, {
    this.accept = MediaType.json,
    this.contentType,
    this.body = BodyKind.none,
    this.auth = Auth.client,
    this.idempotent = false,
  }) : name = '$method $template',
       source = 'test',
       scan = Scan.never;

  /// Key of the route in logs, the scan report and the conformance test.
  final String name;

  /// `GET`, `POST`, `PUT`, `PATCH` or `DELETE`.
  final String method;

  /// Path with `{name}` placeholders, `/contracts/{contract}/stations`.
  final String template;

  /// `Accept`; null sends none.
  final String? accept;

  /// `Content-Type`; null sends none.
  final String? contentType;
  final BodyKind body;
  final Auth auth;

  /// Whether a write may be replayed after a refused credential: a second
  /// send leaves the server as one would (docs/api.md §4.3).
  final bool idempotent;
  final Scan scan;

  /// Where this shape comes from: `android <interface>` (a row of
  /// `tool/api_reference/android_routes.json`), `web <function>` (a call of
  /// `web_routes.json`), or `live` (no official client sends it; the live
  /// scan report must hold it).
  final String source;

  bool get isRead => method == 'GET';

  /// The path with each placeholder replaced by its encoded value. Throws
  /// an [ArgumentError] when a placeholder has no value or a value has no
  /// placeholder: a route is called with exactly its parameters.
  RouteCall at([Map<String, Object> params = const {}]) {
    final used = <String>{};
    final path = template.replaceAllMapped(_placeholder, (m) {
      final key = m[1]!;
      final value = params[key];
      if (value == null) throw ArgumentError('route $name: no value for {$key}');
      used.add(key);
      return Uri.encodeComponent('$value');
    });
    if (used.length != params.length) {
      throw ArgumentError(
        'route $name: no placeholder for ${params.keys.toSet().difference(used)}',
      );
    }
    return RouteCall._(this, path);
  }

  static final _placeholder = RegExp(r'\{(\w+)\}');

  @override
  String toString() => '$name: $method $template';
}

/// A route with its parameters filled in: what [ApiClient] sends.
final class RouteCall {
  const RouteCall._(this.route, this.path);

  final ApiRoute route;
  final String path;
}

/// Every request Biclou sends to `api.cyclocity.fr`.
///
/// Sources: `android ug/x.y` is the Retrofit interface of the official
/// Android app 3.6.1 (DC §7.8); `web f` is the function of the Toulouse
/// website that sends the request (bundle `chunk-L34FY4KI.js`). Both tables
/// are in `tool/api_reference/`. An `Accept: */*` stands for the absence of
/// `Accept` in an official client: a request without `Accept` accepts any
/// type (RFC 9110 §12.5.1).
abstract final class Routes {
  static const _contract = '/contracts/{contract}';
  static const _account = '$_contract/accounts/{accountId}';

  // ---------------------------------------------------------------- auth

  static const clientTokens = ApiRoute._(
    'clientToken.create',
    'POST',
    '/auth/environments/{environment}/client_tokens',
    accept: null,
    contentType: MediaType.json,
    body: BodyKind.json,
    auth: Auth.none,
    source: 'android ug/b.b',
    scan: Scan.never,
  );

  static const accessTokens = ApiRoute._(
    'clientToken.renew',
    'POST',
    '/auth/access_tokens',
    accept: null,
    contentType: MediaType.json,
    body: BodyKind.json,
    auth: Auth.none,
    source: 'android ug/b.a',
    scan: Scan.never,
  );

  // ------------------------------------------- contracts, stations, bikes

  static const contracts = ApiRoute._(
    'contracts',
    'GET',
    '/contracts',
    accept: MediaType.json,
    source: 'live',
  );

  static const stations = ApiRoute._(
    'stations',
    'GET',
    '$_contract/stations',
    accept: MediaType.station,
    source: 'android ug/p.a',
  );

  static const station = ApiRoute._(
    'station',
    'GET',
    '$_contract/stations/{number}',
    accept: MediaType.station,
    source: 'android ug/p.b',
  );

  static const gbfsStatus = ApiRoute._(
    'gbfs.status',
    'GET',
    '$_contract/gbfs/v3/station_status.json',
    accept: MediaType.any,
    auth: Auth.none,
    source: 'android ug/j.b',
  );

  static const gbfsInformation = ApiRoute._(
    'gbfs.information',
    'GET',
    '$_contract/gbfs/v3/station_information.json',
    accept: MediaType.any,
    auth: Auth.none,
    source: 'android ug/j.a',
  );

  /// bikes v4 (the website) for `isReserved`; the Android app reads v3.
  static const bikes = ApiRoute._(
    'bikes',
    'GET',
    '$_contract/bikes',
    accept: MediaType.bikes,
    source: 'live',
  );

  // ------------------------------------------------------ contract content

  static const events = ApiRoute._(
    'events',
    'GET',
    '$_contract/events',
    accept: MediaType.any,
    source: 'android ug/o.b',
  );

  static const news = ApiRoute._(
    'news',
    'GET',
    '$_contract/news/feed/{platform}',
    accept: MediaType.rss,
    source: 'android qi/g.a',
  );

  static const faqs = ApiRoute._(
    'faqs',
    'POST',
    '$_contract/faqs/search',
    accept: MediaType.any,
    contentType: MediaType.json,
    body: BodyKind.json,
    idempotent: true,
    source: 'android ug/i.a',
    scan: Scan.reversible,
  );

  static const offers = ApiRoute._(
    'offers',
    'GET',
    '$_contract/offers',
    accept: MediaType.offer,
    source: 'android ug/k.a',
  );

  static const offer = ApiRoute._(
    'offer',
    'GET',
    '$_contract/offers/{offerId}',
    accept: MediaType.offer,
    source: 'android ug/k.b',
  );

  static const offerGroups = ApiRoute._(
    'offerGroups',
    'GET',
    '$_contract/offerGroups',
    accept: MediaType.offer,
    source: 'live',
  );

  static const offerGroupOffers = ApiRoute._(
    'offerGroup.offers',
    'GET',
    '$_contract/offerGroups/{groupId}/offers',
    accept: MediaType.offer,
    source: 'android ug/k.o',
  );

  static const rewardsConfigurations = ApiRoute._(
    'rewards.configurations',
    'GET',
    '$_contract/rewards/configurations',
    accept: MediaType.rewards,
    source: 'android qi/j.d',
  );

  static const defectTypeGroups = ApiRoute._(
    'defectTypeGroups',
    'GET',
    '$_contract/defect-type-groups',
    accept: MediaType.defectTypeGroup,
    source: 'android qi/b.a',
  );

  static const cgauValid = ApiRoute._(
    'cgau.valid',
    'GET',
    '$_contract/cgau/{type}/valid',
    accept: MediaType.cgau,
    source: 'android ug/k.i',
  );

  static const cgauVersions = ApiRoute._(
    'cgau.versions',
    'GET',
    '$_contract/cgau',
    accept: MediaType.cgau,
    source: 'android ug/k.n',
  );

  static const cgauFile = ApiRoute._(
    'cgau.file',
    'GET',
    '$_contract/cgau/{type}/valid/file',
    accept: MediaType.cgau,
    source: 'android ug/k.k',
  );

  /// A price quote: a contract route, sent with the identity as the iOS
  /// capture shows (docs/api.md §6.5). Charges nothing.
  static const quote = ApiRoute._(
    'quote',
    'POST',
    '$_contract/offers/{offerId}/supplements/badges/{badgeId}/packages',
    accept: MediaType.any,
    contentType: MediaType.json,
    body: BodyKind.json,
    auth: Auth.account,
    idempotent: true,
    source: 'android ug/k.v',
    scan: Scan.reversible,
  );

  // --------------------------------------------------------------- account

  static const accountId = ApiRoute._(
    'accountId',
    'GET',
    '$_contract/accounts/{email}/id',
    accept: MediaType.json,
    auth: Auth.account,
    source: 'android ug/a.d',
  );

  static const account = ApiRoute._(
    'account',
    'GET',
    _account,
    accept: MediaType.account,
    auth: Auth.account,
    source: 'android ug/a.a',
  );

  static const accountUpdate = ApiRoute._(
    'account.update',
    'PATCH',
    _account,
    accept: MediaType.any,
    contentType: MediaType.account,
    body: BodyKind.json,
    auth: Auth.account,
    idempotent: true,
    source: 'android ug/a.c',
    scan: Scan.reversible,
  );

  static const alerts = ApiRoute._(
    'alerts',
    'GET',
    '$_account/alerts',
    accept: MediaType.account,
    auth: Auth.account,
    source: 'android ug/a.f',
  );

  static const accountCgau = ApiRoute._(
    'account.cgau',
    'GET',
    '$_account/cgau',
    accept: MediaType.account,
    auth: Auth.account,
    source: 'android ug/a.g',
  );

  /// The website's request. `Content-Type: application/json` without a body
  /// answered 500 (docs/api.md §10.1 point 22).
  static const bookmarkAdd = ApiRoute._(
    'bookmark.add',
    'POST',
    '$_account/stationbookmarks/{station}',
    accept: MediaType.account,
    contentType: MediaType.account,
    body: BodyKind.emptyObject,
    auth: Auth.account,
    idempotent: true,
    source: 'web addStationToBookMark',
    scan: Scan.reversible,
  );

  static const bookmarkRemove = ApiRoute._(
    'bookmark.remove',
    'DELETE',
    '$_account/stationbookmarks/{station}',
    accept: MediaType.account,
    contentType: MediaType.account,
    auth: Auth.account,
    idempotent: true,
    source: 'web deleteStationFromBookMark',
    scan: Scan.reversible,
  );

  static const subscriptions = ApiRoute._(
    'subscriptions',
    'GET',
    '$_account/subscriptions',
    accept: MediaType.subscription,
    auth: Auth.account,
    source: 'android ug/r.c',
  );

  static const subscription = ApiRoute._(
    'subscription',
    'GET',
    '$_account/subscriptions/{subscriptionId}',
    accept: MediaType.subscription,
    auth: Auth.account,
    source: 'android ug/r.b',
  );

  static const subscriptionStatuses = ApiRoute._(
    'subscription.statuses',
    'GET',
    '$_account/subscriptions/{subscriptionId}/statuses',
    accept: MediaType.subscription,
    auth: Auth.account,
    source: 'android ug/r.a',
  );

  /// A PDF receipt, base64 in JSON. Changes nothing on the server.
  static const periodReceipt = ApiRoute._(
    'receipt',
    'POST',
    '$_account/subscriptions/{subscriptionId}/periods/{periodId}/reports',
    accept: MediaType.json,
    auth: Auth.account,
    idempotent: true,
    source: 'android ug/n.a',
    scan: Scan.reversible,
  );

  static const ongoingTrips = ApiRoute._(
    'trips.ongoing',
    'GET',
    '$_account/trips/ongoing',
    accept: MediaType.trip,
    auth: Auth.account,
    source: 'android ug/s.e',
  );

  static const trips = ApiRoute._(
    'trips',
    'GET',
    '$_account/trips',
    accept: MediaType.trip,
    auth: Auth.account,
    source: 'android ug/s.a',
  );

  /// Releases a bike. The Android app sends the trip type in
  /// `Content-Type` alone (DC §5.6).
  static const unlock = ApiRoute._(
    'unlock',
    'POST',
    '$_account/subscriptions/{subscriptionId}/trips',
    accept: MediaType.any,
    contentType: MediaType.trip,
    body: BodyKind.json,
    auth: Auth.account,
    source: 'android ug/s.d',
    scan: Scan.never,
  );

  static const rateTrip = ApiRoute._(
    'trip.rate',
    'POST',
    '$_account/trips/{tripId}/rate',
    accept: MediaType.any,
    contentType: MediaType.trip,
    body: BodyKind.json,
    auth: Auth.account,
    source: 'android ug/c.c',
    scan: Scan.never,
  );

  static const stats = ApiRoute._(
    'stats',
    'GET',
    '$_account/stats',
    accept: MediaType.stats,
    auth: Auth.account,
    source: 'android ug/q.a',
  );

  static const bookings = ApiRoute._(
    'bookings',
    'GET',
    '$_account/bookings',
    accept: MediaType.any,
    auth: Auth.account,
    source: 'android ug/d.c',
  );

  static const book = ApiRoute._(
    'booking',
    'POST',
    '$_account/bookings',
    accept: MediaType.any,
    contentType: MediaType.json,
    body: BodyKind.json,
    auth: Auth.account,
    source: 'android ug/d.d',
    scan: Scan.never,
  );

  static const rewards = ApiRoute._(
    'rewards',
    'GET',
    '$_account/rewards',
    accept: MediaType.rewards,
    auth: Auth.account,
    source: 'android qi/j.a',
  );

  static const rewardsAutoSpend = ApiRoute._(
    'rewards.autoSpend',
    'PATCH',
    '$_account/rewards',
    accept: MediaType.any,
    contentType: MediaType.rewards,
    body: BodyKind.json,
    auth: Auth.account,
    idempotent: true,
    source: 'android qi/j.e',
    scan: Scan.reversible,
  );

  static const rewardsHistory = ApiRoute._(
    'rewards.history',
    'GET',
    '$_account/rewards/history',
    accept: MediaType.rewards,
    auth: Auth.account,
    source: 'android qi/j.c',
  );

  /// Debits the `PROMOCODE` points.
  static const consumePromocode = ApiRoute._(
    'rewards.promocode',
    'POST',
    '$_account/rewards/consume/promocode',
    accept: MediaType.rewards,
    auth: Auth.account,
    source: 'android qi/j.b',
    scan: Scan.never,
  );

  static const payment = ApiRoute._(
    'payment',
    'GET',
    '$_account/payment',
    accept: MediaType.payment,
    auth: Auth.account,
    source: 'android ug/a.e',
  );

  static const balance = ApiRoute._(
    'balance',
    'GET',
    '$_account/balance',
    accept: MediaType.balance,
    auth: Auth.account,
    source: 'android qi/f.d',
  );

  static const transactions = ApiRoute._(
    'transactions',
    'GET',
    '$_account/transactions',
    accept: MediaType.transaction,
    auth: Auth.account,
    source: 'android qi/f.c',
  );

  static const transaction = ApiRoute._(
    'transaction',
    'GET',
    '$_account/transactions/{transactionId}',
    accept: MediaType.transaction,
    auth: Auth.account,
    source: 'android qi/f.e',
  );

  /// The PDF bill: the transaction type in `Content-Type` on a GET, as
  /// both official clients send it; `Accept: application/pdf` answers 406
  /// (docs/api.md §3.1).
  static const transactionBill = ApiRoute._(
    'transaction.bill',
    'GET',
    '$_account/transactions/{transactionId}/bill',
    accept: MediaType.any,
    contentType: MediaType.transaction,
    auth: Auth.account,
    source: 'android qi/f.a',
  );

  static const sales = ApiRoute._(
    'sales',
    'GET',
    '$_account/sales',
    accept: MediaType.sale,
    auth: Auth.account,
    source: 'android qi/f.b',
  );

  /// Opens a Worldline payment page.
  static const checkout = ApiRoute._(
    'checkout',
    'POST',
    '$_account/pay/checkout',
    accept: MediaType.pay,
    contentType: MediaType.pay,
    body: BodyKind.json,
    auth: Auth.account,
    source: 'web getCheckoutPage',
    scan: Scan.never,
  );

  static const accountOffers = ApiRoute._(
    'offers.available',
    'GET',
    '$_account/offers',
    accept: MediaType.account,
    auth: Auth.account,
    source: 'android ug/k.c',
  );

  static const accountOfferGroupOffers = ApiRoute._(
    'offers.eligibility',
    'GET',
    '$_account/offerGroups/{groupId}/offers',
    accept: MediaType.account,
    auth: Auth.account,
    source: 'android ug/a.b',
  );

  /// Purchases, card registration, account deletion.
  static const processes = ApiRoute._(
    'process',
    'POST',
    '$_account/processes',
    accept: MediaType.processes,
    contentType: MediaType.processes,
    body: BodyKind.json,
    auth: Auth.account,
    source: 'web generic',
    scan: Scan.never,
  );

  /// A message to customer service.
  static const supportMail = ApiRoute._(
    'support.mail',
    'POST',
    '$_account/mail',
    accept: MediaType.multipart,
    body: BodyKind.multipart,
    auth: Auth.account,
    source: 'android qi/e.a',
    scan: Scan.never,
  );

  /// Every route, for the conformance test and the live scan.
  static const all = [
    clientTokens,
    accessTokens,
    contracts,
    stations,
    station,
    gbfsStatus,
    gbfsInformation,
    bikes,
    events,
    news,
    faqs,
    offers,
    offer,
    offerGroups,
    offerGroupOffers,
    rewardsConfigurations,
    defectTypeGroups,
    cgauValid,
    cgauVersions,
    cgauFile,
    quote,
    accountId,
    account,
    accountUpdate,
    alerts,
    accountCgau,
    bookmarkAdd,
    bookmarkRemove,
    subscriptions,
    subscription,
    subscriptionStatuses,
    periodReceipt,
    ongoingTrips,
    trips,
    unlock,
    rateTrip,
    stats,
    bookings,
    book,
    rewards,
    rewardsAutoSpend,
    rewardsHistory,
    consumePromocode,
    payment,
    balance,
    transactions,
    transaction,
    transactionBill,
    sales,
    checkout,
    accountOffers,
    accountOfferGroupOffers,
    processes,
    supportMail,
  ];
}
