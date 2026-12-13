/// Subscriptions (tickets, passes, yearly plans) and their periods
/// (docs/api.md §5.6).
library;

import '../../../core/json.dart';
import 'common.dart';

/// The `periods` filter of `GET .../subscriptions`. Without it only current
/// subscriptions are returned (docs/api.md §5.6).
enum PeriodFilter {
  current('CURRENT'),
  past('PAST'),
  future('FUTURE');

  const PeriodFilter(this.api);

  final String api;
}

/// `statuses[].value` of a subscription (docs/api.md §7.4).
enum SubscriptionStatus {
  /// Ticket or app access without a card: normal. On a card subscription,
  /// the card has not been presented at a dock yet.
  badgeWaitingAssociation('BADGE_WAITING_ASSOCIATION'),
  badgeWaitingMandatoryAssociation('BADGE_WAITING_MANDATORY_ASSOCIATION'),
  badgeTemporaryAssociated('BADGE_TEMPORARY_ASSOCIATED'),
  notValidYet('NOT_VALID_YET'),
  incompleteFile('INCOMPLETE_FILE'),
  addressEmpty('ADDRESS_EMPTY'),
  badgeOrderInProgress('BADGE_ORDER_IN_PROGRESS'),
  expired('EXPIRED'),

  /// An expired short-term subscription becomes `CLOSED` after
  /// `st.close.delay` days.
  closed('CLOSED'),
  unknown('');

  const SubscriptionStatus(this.api);

  final String api;

  static SubscriptionStatus fromApi(String? v) =>
      values.firstWhere((e) => e.api == v, orElse: () => unknown);
}

/// One status entry: `{ value, locking }`, `locking` meaning it blocks use.
final class SubscriptionStatusEntry {
  const SubscriptionStatusEntry({required this.status, required this.value, this.locking = false});

  factory SubscriptionStatusEntry.fromJson(Json json) {
    final value = json.requiredStr('value');
    return SubscriptionStatusEntry(
      status: SubscriptionStatus.fromApi(value),
      value: value,
      locking: json.boolean('locking') ?? false,
    );
  }

  final SubscriptionStatus status;
  final String value;
  final bool locking;
}

/// `periods[].renewalDetails`: which renewal controls the official app shows.
final class RenewalDetails {
  const RenewalDetails({
    this.autoRenewalValue = false,
    this.autoRenewalButton = false,
    this.autoRenewalMessage = false,
    this.manualRenewalButton = false,
  });

  factory RenewalDetails.fromJson(Json json) => RenewalDetails(
    autoRenewalValue: json.boolean('autoRenewalValue') ?? false,
    autoRenewalButton: json.boolean('autoRenewalBtn') ?? false,
    autoRenewalMessage: json.boolean('autoRenewalMsg') ?? false,
    manualRenewalButton: json.boolean('manuRenewalBtn') ?? false,
  );

  final bool autoRenewalValue;
  final bool autoRenewalButton;
  final bool autoRenewalMessage;
  final bool manualRenewalButton;
}

/// One validity period of a subscription; a renewal adds one.
final class SubscriptionPeriod {
  const SubscriptionPeriod({
    required this.id,
    this.subscriptionId,
    this.offerId,
    this.validityStart,
    this.validityEnd,
    this.platform = Platform.unknown,
    this.renewalDetails,
    this.createdAt,
    this.updatedAt,
  });

  factory SubscriptionPeriod.fromJson(Json json) => SubscriptionPeriod(
    id: json.requiredStr('id'),
    subscriptionId: json.str('subscriptionId'),
    offerId: json.integer('offerId') ?? json.obj('subscriptionOptions')?.integer('offerId'),
    validityStart: json.day('validityStart'),
    validityEnd: json.day('validityEnd'),
    platform: Platform.fromApi(json.str('platform')),
    renewalDetails: switch (json.obj('renewalDetails')) {
      final Json r => RenewalDetails.fromJson(r),
      null => null,
    },
    createdAt: json.date('createdAt'),
    updatedAt: json.date('updatedAt'),
  );

  final String id;
  final String? subscriptionId;
  final int? offerId;
  final DateTime? validityStart;
  final DateTime? validityEnd;
  final Platform platform;
  final RenewalDetails? renewalDetails;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool coversAt(DateTime t) =>
      (validityStart == null || !t.isBefore(validityStart!)) &&
      (validityEnd == null || t.isBefore(validityEnd!));
}

/// `GET /accounts/{id}/subscriptions` items, `vnd.subscription.v6`
/// (docs/api.md §5.6).
final class Subscription {
  const Subscription({
    required this.id,
    this.type = PlanType.unknown,
    this.externalRef,
    this.externalSrc,
    this.displayRef,
    this.accountId,
    this.contractCode,
    this.badgeId,
    this.periods = const [],
    this.statuses = const [],
    this.isLocked = false,
  });

  factory Subscription.fromJson(Json json) => Subscription(
    id: json.requiredStr('id'),
    type: PlanType.fromApi(json.str('type')),
    externalRef: json.str('externalRef'),
    externalSrc: json.str('externalSrc'),
    displayRef: json.str('displayRef'),
    accountId: json.str('accountId'),
    contractCode: json.str('contractCode'),
    badgeId: json.integer('badgeId'),
    periods: parseList(json['periods'], SubscriptionPeriod.fromJson, 'subscription period'),
    statuses: parseList(json['statuses'], SubscriptionStatusEntry.fromJson, 'subscription status'),
    isLocked: json.boolean('isLocked') ?? false,
  );

  final String id;
  final PlanType type;

  /// Kiwi identifier (`kiwiId`).
  final String? externalRef;
  final String? externalSrc;

  /// Short reference shown to the user (4 characters).
  final String? displayRef;
  final String? accountId;
  final String? contractCode;

  /// The access medium. Partner cards (TCL, OùRA!...) give longer free time
  /// at Lyon, which no field states (DC §5.4).
  final int? badgeId;
  final List<SubscriptionPeriod> periods;
  final List<SubscriptionStatusEntry> statuses;
  final bool isLocked;

  /// The latest period, by validity end.
  SubscriptionPeriod? get lastPeriod {
    SubscriptionPeriod? best;
    for (final p in periods) {
      final end = p.validityEnd;
      if (best == null ||
          (end != null && (best.validityEnd == null || end.isAfter(best.validityEnd!)))) {
        best = p;
      }
    }
    return best;
  }

  SubscriptionPeriod? periodAt(DateTime t) {
    for (final p in periods) {
      if (p.coversAt(t)) return p;
    }
    return null;
  }

  bool hasStatus(SubscriptionStatus s) => statuses.any((e) => e.status == s);

  /// What the official app keeps before an unlock or a booking: not locked,
  /// no locking status, at least one period (docs/api.md §6.1 step 3). A used
  /// "1 trajet" ticket still passes this test and is refused at unlock
  /// with `trips.exception.invalid.customer.credit`.
  bool get isUsable => !isLocked && periods.isNotEmpty && !statuses.any((s) => s.locking);
}
