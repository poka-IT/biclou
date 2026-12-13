/// Offers, offer groups, badges, eligibility and the price quote
/// (docs/api.md §5.5, §5.6, §6.5).
library;

import '../../../core/json.dart';
import 'common.dart';

/// `type` of a badge, the medium that carries a subscription (docs/api.md §7.4).
enum BadgeType {
  /// The service's own card, sent by post.
  owner('OWNER'),

  /// A partner card, or app-only access.
  external('EXTERNAL'),
  ticket('TICKET'),
  noBadge('NO_BADGE'),
  unknown('');

  const BadgeType(this.api);

  final String api;

  static BadgeType fromApi(String? v) =>
      values.firstWhere((e) => e.api == v, orElse: () => unknown);
}

/// `paymentFrequency` of an offer. `duration` is in days for `IMMEDIATE`,
/// in months for `MONTHLY` (DC §5.4; docs/api.md §7.4).
enum PaymentFrequency {
  immediate('IMMEDIATE'),
  monthly('MONTHLY'),
  unknown('');

  const PaymentFrequency(this.api);

  final String api;

  static PaymentFrequency fromApi(String? v) =>
      values.firstWhere((e) => e.api == v, orElse: () => unknown);
}

/// A badge of an offer, `offer.badges[]` or `GET /badges/{id}` (docs/api.md §5.6).
final class Badge {
  const Badge({
    required this.id,
    this.name,
    this.description,
    this.type = BadgeType.unknown,
    this.paymentMethods = const [],
    this.validityStart,
    this.amountReedit,
    this.isControlledPlugIn = false,
    this.badgeOrder,
    this.canBeOrdered = false,
    this.proofIds = const [],
  });

  factory Badge.fromJson(Json json) => Badge(
    id: json.requiredInt('id'),
    name: json.str('name'),
    description: json.str('description'),
    type: BadgeType.fromApi(json.str('type')),
    paymentMethods: [for (final m in json.strs('paymentMethods')) PaymentMethod.fromApi(m)],
    validityStart: json.day('validityStart'),
    amountReedit: json.integer('amountReedit'),
    isControlledPlugIn: json.boolean('isControlledPlugIn') ?? false,
    badgeOrder: json.integer('badgeOrder'),
    canBeOrdered: json.boolean('canBeOrdered') ?? false,
    proofIds: json.ints('proofIds'),
  );

  final int id;
  final String? name;
  final String? description;
  final BadgeType type;
  final List<PaymentMethod> paymentMethods;
  final DateTime? validityStart;

  /// Price of a replacement (cents), charged by process `CHANGE_BADGE`.
  final int? amountReedit;
  final bool isControlledPlugIn;
  final int? badgeOrder;
  final bool canBeOrdered;
  final List<int> proofIds;
}

/// A supporting document an offer asks for, `offer.proofs[]` (docs/api.md §5.2).
final class OfferProof {
  const OfferProof({
    required this.id,
    this.name,
    this.tacitRenewal = false,
    this.ageMin,
    this.ageMax,
    this.blocking = false,
    this.modelId,
    this.typeReference,
  });

  factory OfferProof.fromJson(Json json) => OfferProof(
    id: json.requiredInt('id'),
    name: json.str('name'),
    tacitRenewal: json.boolean('tacitRenewal') ?? false,
    ageMin: json.integer('ageMin'),
    ageMax: json.integer('ageMax'),
    blocking: json.boolean('blocking') ?? false,
    modelId: json.str('modelId'),
    typeReference: json.str('typeReference'),
  );

  final int id;
  final String? name;
  final bool tacitRenewal;
  final int? ageMin;
  final int? ageMax;
  final bool blocking;

  /// Asset id of a template to fill in.
  final String? modelId;

  /// Sent back as `proofs[].type` in the subscription process.
  final String? typeReference;

  /// The website asks for a proof only when `ageMin <= age <= ageMax`, a
  /// missing bound limiting nothing (Toulouse: parental consent, 14 to 17).
  bool appliesToAge(int age) =>
      (ageMin == null || age >= ageMin!) && (ageMax == null || age <= ageMax!);
}

/// `offer.renewal` (DC §5.4; docs/api.md §5.6). The nested `manualOffers` and
/// `autoOffers` are full offers in the answer (tens of KB at Toulouse);
/// only their ids are kept.
final class OfferRenewal {
  const OfferRenewal({
    this.isAuto = false,
    this.isManual = false,
    this.defaultIsAuto = false,
    this.defaultIsManual = false,
    this.earlyPeriodDays,
    this.expiredRenewalPeriodDays,
    this.manualOfferIds = const [],
    this.autoOfferIds = const [],
  });

  factory OfferRenewal.fromJson(Json json) => OfferRenewal(
    isAuto: json.boolean('isAuto') ?? false,
    isManual: json.boolean('isManual') ?? false,
    defaultIsAuto: json.boolean('defaultIsAuto') ?? false,
    defaultIsManual: json.boolean('defaultIsManual') ?? false,
    earlyPeriodDays: json.integer('earlyPeriod'),
    expiredRenewalPeriodDays: json.integer('expiredRenewalPeriod'),
    manualOfferIds: _offerIds(json['manualOffers']),
    autoOfferIds: _offerIds(json['autoOffers']),
  );

  final bool isAuto;
  final bool isManual;
  final bool defaultIsAuto;
  final bool defaultIsManual;
  final int? earlyPeriodDays;
  final int? expiredRenewalPeriodDays;
  final List<int> manualOfferIds;
  final List<int> autoOfferIds;
}

List<int> _offerIds(Object? v) {
  if (v is! List) return const [];
  return [
    for (final e in v)
      if ((e is Map ? asInt(e['id']) : asInt(e)) case final int id) id,
  ];
}

/// An offer, `GET /offers` and `GET /offers/{id}` in `vnd.offer.v2`
/// (docs/api.md §5.6). Prices are cents.
final class Offer {
  const Offer({
    required this.id,
    this.title,
    this.description,
    this.shortDescription,
    this.accountType,
    this.contractCode,
    this.type = PlanType.unknown,
    this.price = 0,
    this.duration,
    this.invoicingLag,
    this.validityStart,
    this.validityEnd,
    this.badges = const [],
    this.hasCampaigns = false,
    this.platforms = const [],
    this.paymentMethods = const [],
    this.paymentFrequency = PaymentFrequency.unknown,
    this.proofs = const [],
    this.renewal,
    this.nbTickets,
    this.optionIds = const [],
    this.supplementIds = const [],
    this.relatedOfferIds = const [],
    this.creditedOffer = false,
    this.ageMin,
    this.ageMax,
  });

  factory Offer.fromJson(Json json) => Offer(
    id: json.requiredInt('id'),
    title: json.str('title'),
    description: json.str('description'),
    shortDescription: json.str('shortDescription'),
    accountType: json.str('accountType'),
    contractCode: json.str('contractCode'),
    type: PlanType.fromApi(json.str('type')),
    price: json.integer('price') ?? 0,
    duration: json.integer('duration'),
    invoicingLag: json.integer('invoicingLag'),
    validityStart: json.day('validityStart'),
    validityEnd: json.day('validityEnd'),
    badges: parseList(json['badges'], Badge.fromJson, 'offer badge'),
    hasCampaigns: json.boolean('hasCampaigns') ?? false,
    platforms: [for (final p in json.strs('platforms')) Platform.fromApi(p)],
    paymentMethods: [for (final m in json.strs('paymentMethods')) PaymentMethod.fromApi(m)],
    paymentFrequency: PaymentFrequency.fromApi(json.str('paymentFrequency')),
    proofs: parseList(json['proofs'], OfferProof.fromJson, 'offer proof'),
    renewal: switch (json.obj('renewal')) {
      final Json r => OfferRenewal.fromJson(r),
      null => null,
    },
    nbTickets: json.integer('nbTickets'),
    optionIds: json.ints('optionIds'),
    supplementIds: json.ints('supplementIds'),
    relatedOfferIds: _offerIds(json['relatedOffers']),
    creditedOffer: json.boolean('creditedOffer') ?? false,
    ageMin: json.integer('ageMin'),
    ageMax: json.integer('ageMax'),
  );

  final int id;
  final String? title;

  /// HTML.
  final String? description;

  /// HTML.
  final String? shortDescription;

  /// `END_USER`, `ENTERPRISE`, `VIP`.
  final String? accountType;
  final String? contractCode;
  final PlanType type;

  /// Cents, per [paymentFrequency] period.
  final int price;

  /// Days for [PaymentFrequency.immediate], months for
  /// [PaymentFrequency.monthly].
  final int? duration;
  final int? invoicingLag;
  final DateTime? validityStart;
  final DateTime? validityEnd;
  final List<Badge> badges;
  final bool hasCampaigns;
  final List<Platform> platforms;
  final List<PaymentMethod> paymentMethods;
  final PaymentFrequency paymentFrequency;
  final List<OfferProof> proofs;
  final OfferRenewal? renewal;

  /// Up to this many tickets in one purchase (`ST` offers).
  final int? nbTickets;
  final List<int> optionIds;
  final List<int> supplementIds;
  final List<int> relatedOfferIds;
  final bool creditedOffer;
  final int? ageMin;
  final int? ageMax;

  bool get isOnMobile => platforms.contains(Platform.mobile);

  /// Whether [t] falls within the offer's sale dates, the end day included.
  bool isValidAt(DateTime t) =>
      (validityStart == null || !t.isBefore(validityStart!)) &&
      (validityEnd == null || t.isBefore(validityEnd!.add(const Duration(days: 1))));
}

/// An offer group (a section of the purchase screen), `GET /offerGroups`
/// (docs/api.md §5.6).
final class OfferGroup {
  const OfferGroup({
    required this.id,
    this.title,
    this.description,
    this.contractCode,
    this.platforms = const [],
    this.offerIds = const [],
    this.position,
  });

  factory OfferGroup.fromJson(Json json) => OfferGroup(
    id: json.requiredInt('id'),
    title: json.str('title'),
    description: json.str('description'),
    contractCode: json.str('contractCode'),
    platforms: [for (final p in json.strs('platforms')) Platform.fromApi(p)],
    offerIds: json.ints('offerIds'),
    position: json.integer('position'),
  );

  final int id;
  final String? title;

  /// HTML.
  final String? description;
  final String? contractCode;
  final List<Platform> platforms;
  final List<int> offerIds;
  final int? position;
}

/// `eligibilityDetails` (docs/api.md §7.4).
enum EligibilityDetail {
  eligible('ELIGIBLE'),
  offerAgeInvalid('OFFER_AGE_INVALID'),
  alreadyValidSubscription('ALREADY_VALID_SUBSCRIPTION'),
  batterySubscriptionIneligible('BATTERY_SUBSCRIPTION_INELIGIBLE'),
  unknown('');

  const EligibilityDetail(this.api);

  final String api;

  static EligibilityDetail fromApi(String? v) =>
      values.firstWhere((e) => e.api == v, orElse: () => unknown);
}

/// `GET /accounts/{id}/offerGroups/{g}/offers` items:
/// `{ offerId, eligible, eligibilityDetails }` (docs/api.md §5.5).
final class OfferEligibility {
  const OfferEligibility({
    required this.offerId,
    required this.eligible,
    this.detail = EligibilityDetail.unknown,
    this.rawDetail,
  });

  factory OfferEligibility.fromJson(Json json) {
    final raw = json.str('eligibilityDetails');
    return OfferEligibility(
      offerId: json.requiredInt('offerId'),
      eligible: json.boolean('eligible') ?? false,
      detail: EligibilityDetail.fromApi(raw),
      rawDetail: raw,
    );
  }

  final int offerId;
  final bool eligible;
  final EligibilityDetail detail;
  final String? rawDetail;
}

/// The body of a price quote,
/// `POST /offers/{o}/supplements/badges/{b}/packages` (docs/api.md §6.5). The
/// official app sends every key, `null` included.
final class QuoteRequest {
  const QuoteRequest({
    required this.subscriptionStart,
    this.birthDate,
    this.paymentMethod,
    this.promocode,
    this.renewal = false,
    this.supplements = const [],
    this.deliveryType,
    this.bikeModelId,
  });

  /// Chosen start for a ticket, otherwise the end of the current period or
  /// now. Sent in local wall time, `yyyy-MM-ddTHH:mm:ss`.
  final DateTime subscriptionStart;

  /// `yyyy-MM-dd`, for a complete account with a payment method.
  final String? birthDate;
  final PaymentMethod? paymentMethod;
  final String? promocode;
  final bool renewal;
  final List<Object?> supplements;
  final String? deliveryType;
  final int? bikeModelId;

  Json toJson() => {
    'supplements': supplements,
    'promocode': promocode,
    'subscriptionStart': formatLocalDateTime(subscriptionStart),
    'birthDate': birthDate,
    'paymentMethod': paymentMethod?.api,
    'deliveryType': deliveryType,
    'bikeModelId': bikeModelId,
    'renewal': renewal,
  };
}

/// One line of a quote's `itemSales`.
final class QuoteItemSale {
  const QuoteItemSale({
    this.amount = 0,
    this.nature = TransactionNature.unknown,
    this.date,
    this.direction = Direction.unknown,
  });

  factory QuoteItemSale.fromJson(Json json) => QuoteItemSale(
    amount: json.integer('amount') ?? 0,
    nature: TransactionNature.fromApi(json.str('nature')),
    date: json.date('date'),
    direction: Direction.fromApi(json.str('direction')),
  );

  final int amount;
  final TransactionNature nature;
  final DateTime? date;
  final Direction direction;
}

/// The answer of a quote (a "package"). Nothing is charged (docs/api.md §6.5).
final class Quote {
  const Quote({
    this.offerId,
    this.subtypeKiwiId,
    this.initialPrice = 0,
    this.reductionAmount = 0,
    this.finalPrice = 0,
    this.optionOnlinePrice = 0,
    this.optionShopPrice = 0,
    this.subscriptionEndDate,
    this.isBlocking = false,
    this.paymentMethods = const [],
    this.itemSales = const [],
  });

  factory Quote.fromJson(Json json) => Quote(
    offerId: json.integer('offerId'),
    subtypeKiwiId: json.integer('subtypeKiwiId'),
    initialPrice: json.integer('initialPrice') ?? 0,
    reductionAmount: json.integer('reductionAmount') ?? 0,
    finalPrice: json.integer('finalPrice') ?? 0,
    optionOnlinePrice: json.integer('optionOnlinePrice') ?? 0,
    optionShopPrice: json.integer('optionShopPrice') ?? 0,
    subscriptionEndDate: json.date('subscriptionEndDate'),
    isBlocking: json.boolean('isBlocking') ?? false,
    paymentMethods: [for (final m in json.strs('paymentMethods')) PaymentMethod.fromApi(m)],
    itemSales: parseList(json['itemSales'], QuoteItemSale.fromJson, 'quote item'),
  );

  final int? offerId;
  final int? subtypeKiwiId;
  final int initialPrice;
  final int reductionAmount;
  final int finalPrice;
  final int optionOnlinePrice;
  final int optionShopPrice;
  final DateTime? subscriptionEndDate;
  final bool isBlocking;
  final List<PaymentMethod> paymentMethods;
  final List<QuoteItemSale> itemSales;

  /// Price of [tickets] tickets: the quote covers one, a reduction counts
  /// once (the official app's formula, docs/api.md §6.5).
  int totalFor(int tickets) => finalPrice + (tickets - 1) * initialPrice;
}
