/// The process engine: subscriptions, card registration, defect reports,
/// selfcare, account deletion (docs/api.md §3.5, §5.11).
library;

import '../../../core/error/failure.dart';
import '../../../core/json.dart';

/// `type` of a process (docs/api.md §7.5).
enum ProcessType {
  shortTermSubscription('SHORT_TERM_SUBSCRIPTION_V2'),
  longTermSubscription('LONG_TERM_SUBSCRIPTION_V2'),
  manualResubscription('MANUAL_RESUBSCRIPTION_V2'),
  changeBadge('CHANGE_BADGE'),
  registerCard('REGISTER_CB'),
  registerAdp('REGISTER_ADP'),
  registerPaymentMethod('REGISTER_PAYMENT_METHOD'),
  adpSubscription('ADP_SUBSCRIPTION'),
  invoiceTransaction('INVOICE_TRANSACTION'),
  batterySubscription('BATTERY_SUBSCRIPTION'),
  vldSubscription('VLD_SUBSCRIPTION'),
  vldResubscription('VLD_RESUBSCRIPTION'),
  parkingSubscription('PARKING_SUBSCRIPTION'),
  parkingResubscription('PARKING_RESUBSCRIPTION'),
  createBikeDefect('CREATE_BIKE_DEFECT'),
  accountUnsubscribe('ACCOUNT_UNSUBSCRIBE'),
  stationSubscription('STATION_SUBSCRIPTION'),
  createCab('CREATE_CAB'),
  createSalesforceCase('CREATE_SALESFORCE_CASE'),
  selfcareReturnedBike('SELFCARE_RETURNED_BIKE'),
  selfcareTripAmount('SELFCARE_TRIP_AMOUNT'),
  selfcareRescindSubscription('SELFCARE_RESCIND_SUBSCRIPTION'),
  selfcareCreateCase('SELFCARE_CREATE_CASE'),
  selfcareVia('SELFCARE_VIA'),
  selfcareUnsubscribe('SELFCARE_UNSUBSCRIBE'),
  redefineAccountEmail('REDEFINE_ACCOUNT_EMAIL'),
  createSponsorshipPromocode('CREATE_SPONSORSHIP_PROMOCODE'),
  unknown('');

  const ProcessType(this.api);

  final String api;

  static ProcessType fromApi(String? v) =>
      values.firstWhere((e) => e.api == v, orElse: () => unknown);
}

/// The Java type prefixes of process parameters (docs/api.md §3.5). The web
/// front writes `<[Format:java.lang.Long]>`; the mobile apps put spaces
/// around the colon, the form used here. The server accepts both.
abstract final class ProcessFormat {
  static const longPrefix = '<[Format : java.lang.Long]>';
  static const datePrefix = '<[Format : java.util.Date]>';
  static const uuidPrefix = '<[Format : java.util.UUID]>';

  /// `offerId`, `badgeId`, `kiwiId`, `bikeModelId`, `bikeNumber`.
  static String long(int v) => '$longPrefix$v';

  /// `startDate`, `subscriptionStart`, `endDate`: epoch milliseconds.
  static String date(DateTime v) => '$datePrefix${v.millisecondsSinceEpoch}';

  /// `subscriptionId`, `transactionId`, `tripId`, `saleId`,
  /// `bikeDefectTypeId`, `accountId`, `parkingId`, `deliveryShopId`, and
  /// `proofs[].documentId`.
  static String uuid(String v) => '$uuidPrefix$v';
}

/// The "browser" parameters the apps add to subscriptions and card
/// registration for 3-D Secure (docs/api.md §6.5).
final class BrowserInfo {
  const BrowserInfo({
    required this.screenWidth,
    required this.screenHeight,
    required this.timeZoneOffset,
    this.colorDepth = 32,
    this.javaEnabled = true,
  });

  final int screenWidth;
  final int screenHeight;

  /// JavaScript `getTimezoneOffset()` convention: minutes, sign reversed,
  /// `-60` for UTC+1. See [jsTimeZoneOffset].
  final int timeZoneOffset;
  final int colorDepth;
  final bool javaEnabled;

  /// The offset of [local] in the `browserTimeZone` convention.
  static int jsTimeZoneOffset(DateTime local) => -local.timeZoneOffset.inMinutes;

  void addTo(ProcessParams p) => p
    ..boolean('browserJavaEnabled', javaEnabled)
    ..number('browserTimeZone', timeZoneOffset)
    ..number('browserColorDepth', colorDepth)
    ..number('browserScreenWidth', screenWidth)
    ..number('browserScreenHeight', screenHeight);
}

/// Builds the flat `parameters` map the way the Android app does: a `null`
/// value or an empty string is dropped, an empty list is kept, typed values
/// carry the prefixes of [ProcessFormat] (docs/api.md §3.5).
final class ProcessParams {
  final _values = <String, Object?>{};

  void string(String key, String? v) {
    if (v != null && v.isNotEmpty) _values[key] = v;
  }

  void long(String key, int? v) {
    if (v != null) _values[key] = ProcessFormat.long(v);
  }

  void date(String key, DateTime? v) {
    if (v != null) _values[key] = ProcessFormat.date(v);
  }

  void uuid(String key, String? v) {
    if (v != null && v.isNotEmpty) _values[key] = ProcessFormat.uuid(v);
  }

  void boolean(String key, bool? v) {
    if (v != null) _values[key] = v;
  }

  /// A bare number, untyped (`nbTickets`, `amount`, the browser values).
  void number(String key, num? v) {
    if (v != null) _values[key] = v;
  }

  /// A list, sent even when empty (`supplements`, `optionIds`, `proofs`).
  void list(String key, List<Object?> v) => _values[key] = v;

  Map<String, Object?> build() => Map.unmodifiable(_values);
}

/// A process to run, `POST /accounts/{id}/processes[?returns=...]`
/// (docs/api.md §5.11). Use the named constructors for the flows the doc
/// describes, or [ProcessRequest.new] with a [ProcessParams] map.
final class ProcessRequest {
  const ProcessRequest(this.type, this.parameters, {this.returns = const []});

  /// Buy a ticket or pass with the registered card (docs/api.md §6.5). The
  /// "Inviter un ami" ticket uses the same process with the [promocode],
  /// offer and badge returned by `rewards/consume/promocode`, and no
  /// [cgauVersion] (§5.9).
  factory ProcessRequest.shortTermSubscription({
    required int offerId,
    required int badgeId,
    required String badgeType,
    required BrowserInfo browser,
    String? cgauVersion,
    DateTime? startDate,
    int? nbTickets,
    String? promocode,
    bool optInSystem = false,
    bool optInPartner = false,
  }) {
    final p = ProcessParams()
      ..string('platform', 'MOBILE')
      ..string('badgeType', badgeType)
      ..long('badgeId', badgeId)
      ..long('offerId', offerId)
      ..date('startDate', startDate)
      ..string('cgauVersion', cgauVersion)
      ..list('supplements', const [])
      ..list('optionIds', const [])
      ..string('promocode', promocode)
      ..boolean('optInPartner', optInPartner)
      ..boolean('optInSystem', optInSystem)
      ..number('nbTickets', nbTickets);
    browser.addTo(p);
    return ProcessRequest(ProcessType.shortTermSubscription, p.build());
  }

  /// Confirm a card entered on the Worldline page of `pay/checkout`
  /// (docs/api.md §6.5). [orphan] is true for a card change outside any
  /// purchase. A cancelled page answers `inError` with
  /// `pay.exception.checkout.payment-infos.not.found` in the message; a
  /// refused card with code `throwExceptionAction.general.exception`.
  factory ProcessRequest.registerPaymentMethod({
    required String checkoutId,
    required BrowserInfo browser,
    bool orphan = true,
  }) {
    final p = ProcessParams()
      ..number('amount', 0)
      ..boolean('orphan', orphan)
      ..string('checkoutId', checkoutId);
    browser.addTo(p);
    return ProcessRequest(ProcessType.registerPaymentMethod, p.build());
  }

  /// Report a bike defect, the "je déconseille ce vélo" screen (docs/api.md
  /// §6.4). [defectTypeId] is the `id` of a defect type of
  /// `defect-type-groups`. [blockBike] is the "Ne plus proposer ce vélo aux
  /// utilisateurs" switch. No trip id: the report is tied to the bike.
  factory ProcessRequest.createBikeDefect({
    required String defectTypeId,
    required int bikeNumber,
    required String accountId,
    required String contract,
    required bool blockBike,
    String? comment,
    bool fromSelfcare = false,
  }) {
    final p = ProcessParams()
      ..uuid('bikeDefectTypeId', defectTypeId)
      ..long('bikeNumber', bikeNumber)
      ..string('bikeDefectDomain', 'BIKE')
      ..boolean('bikeDefectIsClosed', false)
      ..string('bikeDefectComment', comment?.trim())
      ..string('bikeDefectUserType', 'CUSTOMER')
      ..uuid('accountId', accountId)
      ..boolean('bikeDefectDeclaredBlocked', blockBike)
      ..string('platform', 'MOBILE')
      ..string('contract', contract)
      ..string('processOrigin', fromSelfcare ? 'Selfcare' : null);
    return ProcessRequest(ProcessType.createBikeDefect, p.build());
  }

  /// Delete the account (DC §6.5; docs/api.md §6.6). Final: the operator purges the
  /// data and closes the subscriptions.
  factory ProcessRequest.accountUnsubscribe({bool fromSelfcare = false}) {
    final p = ProcessParams()
      ..string('platform', 'MOBILE')
      ..string('processOrigin', fromSelfcare ? 'Selfcare' : null);
    return ProcessRequest(ProcessType.accountUnsubscribe, p.build());
  }

  /// Dispute the amount of a trip (docs/api.md §6.6). The verdict comes back in
  /// `results.incident_type`. [saleId] comes from `GET /sales?infoType=TRIP`;
  /// [arrivalStation] and [endDate] only when the user corrected them.
  factory ProcessRequest.selfcareTripAmount({
    required String tripId,
    required String subscriptionId,
    required String saleId,
    int? arrivalStation,
    DateTime? endDate,
  }) {
    final p = ProcessParams()
      ..uuid('tripId', tripId)
      ..uuid('subscriptionId', subscriptionId)
      ..uuid('saleId', saleId)
      ..string('stationId', arrivalStation?.toString())
      ..date('endDate', endDate)
      ..string('origin', 'WEBFORM_APPLI')
      ..string('platform', 'MOBILE');
    return ProcessRequest(
      ProcessType.selfcareTripAmount,
      p.build(),
      returns: const ['incident_type'],
    );
  }

  final ProcessType type;
  final Map<String, Object?> parameters;

  /// Values the server should compute and return in `results` (§6.6).
  final List<String> returns;

  Json toJson() => {'type': type.api, 'parameters': parameters};
}

/// `error` of a process in error: `{ type, code, message, complement }`.
/// Some carry only a `message` starting with the status and the code
/// (`404:pay.exception...:Payment Infos cannot be found...`), others only a
/// `code` (docs/api.md §6.5).
final class ProcessError {
  const ProcessError({this.type, this.code, this.message, this.complement});

  factory ProcessError.fromJson(Json json) => ProcessError(
    type: json.str('type'),
    code: json.str('code'),
    message: json.str('message'),
    complement: json.str('complement'),
  );

  /// `FUNCTIONAL`...
  final String? type;
  final String? code;
  final String? message;

  /// Server-side state machine trace, for the log only.
  final String? complement;

  static final _embedded = RegExp(r'^\s*\d{3}\s*:\s*([A-Za-z][\w.\-]*)\s*(?::|$)');

  /// [code], or the code embedded in [message].
  String? get businessCode {
    if (code != null && code!.isNotEmpty) return code;
    final m = _embedded.firstMatch(message ?? '');
    return m?[1];
  }

  /// The HTTP status embedded at the start of [message], if any.
  int? get embeddedStatus =>
      int.tryParse(RegExp(r'^\s*(\d{3})\s*:').firstMatch(message ?? '')?[1] ?? '');
}

/// The answer of a process: `200` with `inError`, `toResume`, `results`
/// and `error` (docs/api.md §3.2, §6.5). A process can fail while HTTP says 200.
final class ProcessResult {
  const ProcessResult({
    this.executionId,
    this.type = ProcessType.unknown,
    this.rawType,
    this.inError = false,
    this.toResume = false,
    this.startTime,
    this.endTime,
    this.results = const {},
    this.error,
  });

  factory ProcessResult.fromJson(Json json) {
    final raw = json.str('type');
    return ProcessResult(
      executionId: json.str('executionId'),
      type: ProcessType.fromApi(raw),
      rawType: raw,
      inError: json.boolean('inError') ?? false,
      toResume: json.boolean('toResume') ?? false,
      startTime: json.date('startTime'),
      endTime: json.date('endTime'),
      results: json.obj('results') ?? const {},
      error: switch (json.obj('error')) {
        final Json e => ProcessError.fromJson(e),
        null => null,
      },
    );
  }

  /// Id for `PATCH .../processes/{executionId}` (resume) and the log.
  final String? executionId;
  final ProcessType type;
  final String? rawType;
  final bool inError;

  /// An external step (3-D Secure return) is awaited before a `PATCH`.
  final bool toResume;
  final DateTime? startTime;
  final DateTime? endTime;

  /// Values asked for with `returns`, unprefixed (`incident_type`).
  final Map<String, Object?> results;
  final ProcessError? error;

  bool get succeeded => !inError && !toResume;

  /// A value of [results] as text.
  String? result(String key) => results.str(key);

  /// The failure to report when [inError]: a business failure carrying the
  /// process error code (catalogued in `ApiError` when known).
  AppFailure? failure(String operation) {
    if (!inError) return null;
    return AppFailure(
      FailureKind.business,
      code: error?.businessCode ?? 'process.inError',
      status: error?.embeddedStatus,
      serverMessage: error?.message,
      operation: operation,
    );
  }
}
