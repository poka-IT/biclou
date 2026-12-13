/// Payment method, balance, transactions, sales and the hosted checkout
/// (docs/api.md §5.8). Amounts are integer cents.
library;

import '../../../core/json.dart';
import 'common.dart';
import 'trip.dart';

/// `GET /accounts/{id}/payment`, `vnd.payment.v3` (docs/api.md §5.8). A new
/// account has only `{ id, paymentValid: false }`.
final class PaymentMethodInfo {
  const PaymentMethodInfo({
    this.id,
    this.method = PaymentMethod.unknown,
    this.provider,
    this.isValid = false,
    this.maskedCardNumber,
    this.cardExpiration,
    this.createdAt,
    this.updatedAt,
  });

  factory PaymentMethodInfo.fromJson(Json json) => PaymentMethodInfo(
    id: json.str('id'),
    method: PaymentMethod.fromApi(json.str('paymentMethod')),
    provider: json.str('paymentProvider'),
    isValid: json.boolean('paymentValid') ?? false,
    maskedCardNumber: json.str('cardNumber'),
    cardExpiration: json.day('cardExpirationDate'),
    createdAt: json.date('createdAt'),
    updatedAt: json.date('updatedAt'),
  );

  final String? id;
  final PaymentMethod method;

  /// `CB_OGONE` (Worldline).
  final String? provider;

  /// `paymentValid`: the official app refuses an unlock or a booking
  /// without it (docs/api.md §6.1).
  final bool isValid;

  /// `************1234`.
  final String? maskedCardNumber;
  final DateTime? cardExpiration;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// The last four digits of the card, when known.
  String? get cardLast4 {
    final n = maskedCardNumber;
    if (n == null || n.length < 4) return null;
    return n.substring(n.length - 4);
  }

  @override
  bool operator ==(Object other) =>
      other is PaymentMethodInfo &&
      other.id == id &&
      other.method == method &&
      other.provider == provider &&
      other.isValid == isValid &&
      other.maskedCardNumber == maskedCardNumber &&
      other.cardExpiration == cardExpiration &&
      other.updatedAt == updatedAt;

  @override
  int get hashCode =>
      Object.hash(id, method, provider, isValid, maskedCardNumber, cardExpiration, updatedAt);
}

/// `GET /accounts/{id}/balance`, `vnd.balance.v1`: amounts in cents
/// (docs/api.md §5.8).
final class Balance {
  const Balance({this.due = 0, this.dueToControl = 0, this.credit = 0});

  factory Balance.fromJson(Json json) => Balance(
    due: json.integer('due') ?? 0,
    dueToControl: json.integer('dueToControl') ?? 0,
    credit: json.integer('credit') ?? 0,
  );

  final int due;
  final int dueToControl;
  final int credit;

  @override
  bool operator ==(Object other) =>
      other is Balance &&
      other.due == due &&
      other.dueToControl == dueToControl &&
      other.credit == credit;

  @override
  int get hashCode => Object.hash(due, dueToControl, credit);
}

/// A card charge, `GET /accounts/{id}/transactions` (docs/api.md §5.8). The
/// detail (`/transactions/{txId}`) adds [sales].
final class Transaction {
  const Transaction({
    required this.id,
    this.contractCode,
    this.accountId,
    this.status = PaymentStatus.unknown,
    this.nature = TransactionNature.unknown,
    this.amount = 0,
    this.offerId,
    this.paymentRef,
    this.paymentProvider,
    this.submissionNumber,
    this.paybackAmount = 0,
    this.sales = const [],
    this.createdAt,
    this.updatedAt,
  });

  factory Transaction.fromJson(Json json) => Transaction(
    id: json.requiredStr('id'),
    contractCode: json.str('contractCode'),
    accountId: json.str('accountId'),
    status: PaymentStatus.fromApi(json.str('status')),
    nature: TransactionNature.fromApi(json.str('nature')),
    amount: json.integer('amount') ?? 0,
    offerId: json.integer('offerId'),
    paymentRef: json.str('paymentRef'),
    paymentProvider: json.str('paymentProvider'),
    submissionNumber: json.integer('submissionNumber'),
    paybackAmount: json.integer('paybackAmount') ?? 0,
    sales: parseList(json['sales'], Sale.fromJson, 'transaction sale'),
    createdAt: json.date('createdAt'),
    updatedAt: json.date('updatedAt'),
  );

  final String id;
  final String? contractCode;
  final String? accountId;
  final PaymentStatus status;
  final TransactionNature nature;

  /// Cents charged.
  final int amount;
  final int? offerId;
  final String? paymentRef;
  final String? paymentProvider;
  final int? submissionNumber;
  final int paybackAmount;

  /// Detail only: the sale lines (a consumption and its discount, say).
  final List<Sale> sales;
  final DateTime? createdAt;
  final DateTime? updatedAt;
}

/// `saleAdditionnalInfo.type` (docs/api.md §5.8, §6.6).
enum SaleInfoType {
  /// A billed trip: `additionalInfos` is the trip.
  trip('TRIP'),

  /// A purchase or renewal: `additionalInfos` is `{ periodId }`.
  period('PERIOD'),
  unknown('');

  const SaleInfoType(this.api);

  final String api;

  static SaleInfoType fromApi(String? v) =>
      values.firstWhere((e) => e.api == v, orElse: () => unknown);
}

/// `saleAdditionnalInfo` (sic) of a sale.
final class SaleInfo {
  const SaleInfo({required this.type, this.id, this.trip, this.periodId});

  factory SaleInfo.fromJson(Json json) {
    final type = SaleInfoType.fromApi(json.str('type'));
    final extra = json.obj('additionalInfos');
    Trip? trip;
    if (type == SaleInfoType.trip && extra != null && extra.str('id') != null) {
      trip = Trip.fromJson(extra);
    }
    return SaleInfo(type: type, id: json.str('id'), trip: trip, periodId: extra?.str('periodId'));
  }

  final SaleInfoType type;

  /// For a trip, its `movementRef`.
  final String? id;

  /// The billed trip, complete with station names, even when `GET /trips`
  /// has stripped or lost it (docs/api.md §6.3).
  final Trip? trip;
  final String? periodId;
}

/// A sale line, `GET /accounts/{id}/sales` or `sales[]` of a transaction
/// detail (docs/api.md §5.8).
final class Sale {
  const Sale({
    required this.id,
    this.contractCode,
    this.accountId,
    this.subscriptionId,
    this.externalRef,
    this.nature = TransactionNature.unknown,
    this.date,
    this.amount = 0,
    this.direction = Direction.unknown,
    this.status = PaymentStatus.unknown,
    this.transactionId,
    this.subscriptionType = PlanType.unknown,
    this.platform = Platform.unknown,
    this.accountType,
    this.paybackAmount = 0,
    this.info,
    this.createdAt,
    this.updatedAt,
  });

  factory Sale.fromJson(Json json) => Sale(
    id: json.requiredStr('id'),
    contractCode: json.str('contractCode'),
    accountId: json.str('accountId'),
    subscriptionId: json.str('subscriptionId'),
    externalRef: json.str('externalRef'),
    nature: TransactionNature.fromApi(json.str('nature')),
    date: json.date('date'),
    amount: json.integer('amount') ?? 0,
    direction: Direction.fromApi(json.str('direction')),
    status: PaymentStatus.fromApi(json.str('status')),
    transactionId: json.str('transactionId'),
    subscriptionType: PlanType.fromApi(json.str('subscriptionType')),
    platform: Platform.fromApi(json.str('platform')),
    accountType: json.str('accountType'),
    paybackAmount: json.integer('paybackAmount') ?? 0,
    info: switch (json.obj('saleAdditionnalInfo')) {
      final Json i => SaleInfo.fromJson(i),
      null => null,
    },
    createdAt: json.date('createdAt'),
    updatedAt: json.date('updatedAt'),
  );

  /// The `saleId` of a selfcare trip-amount dispute (docs/api.md §6.6).
  final String id;
  final String? contractCode;
  final String? accountId;
  final String? subscriptionId;
  final String? externalRef;
  final TransactionNature nature;
  final DateTime? date;

  /// Cents.
  final int amount;
  final Direction direction;
  final PaymentStatus status;

  /// The charge that collected it, usually a few days later.
  final String? transactionId;
  final PlanType subscriptionType;
  final Platform platform;
  final String? accountType;
  final int paybackAmount;
  final SaleInfo? info;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  int get signedAmount => direction == Direction.credit ? -amount : amount;
}

/// The body of `POST /accounts/{id}/pay/checkout`, mobile form
/// (docs/api.md §6.5).
final class CheckoutRequest {
  const CheckoutRequest({required this.returnUrl, this.paymentMethods = const [PaymentMethod.cb]});

  /// Where Worldline sends the browser back, whether a card was entered or
  /// the page was cancelled: only `REGISTER_PAYMENT_METHOD` tells.
  final String returnUrl;
  final List<PaymentMethod> paymentMethods;

  Json toJson() => {
    'paymentMethods': [for (final m in paymentMethods) m.api],
    'returnUrl': returnUrl,
  };
}

/// The checkout answer: the Worldline hosted page to open (docs/api.md §6.5).
/// [id] is the `checkoutId` of process `REGISTER_PAYMENT_METHOD`.
final class CheckoutSession {
  const CheckoutSession({required this.id, required this.redirectUrl});

  factory CheckoutSession.fromJson(Json json) =>
      CheckoutSession(id: json.requiredStr('id'), redirectUrl: json.requiredStr('redirectUrl'));

  final String id;
  final String redirectUrl;
}
