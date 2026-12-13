/// Loyalty points: balance, history, programme rules (docs/api.md §5.9).
library;

import '../../../core/json.dart';
import 'common.dart';

/// `GET /accounts/{id}/rewards` (docs/api.md §5.9). A new account answers
/// `404 rewards.exception.notfound.account`, read as [RewardsBalance.empty].
final class RewardsBalance {
  const RewardsBalance({
    this.contractName,
    this.accountId,
    this.balance = 0,
    this.autoSpend = false,
    this.total = 0,
    this.friendsInvitedCount = 0,
  });

  factory RewardsBalance.fromJson(Json json) => RewardsBalance(
    contractName: json.str('contractName'),
    accountId: json.str('accountId'),
    balance: json.integer('balance') ?? 0,
    autoSpend: json.boolean('autoSpend') ?? false,
    total: json.integer('total') ?? 0,
    friendsInvitedCount: json.integer('friendsInvitedCount') ?? 0,
  );

  static const empty = RewardsBalance();

  final String? contractName;
  final String? accountId;

  /// Points available now.
  final int balance;

  /// Spend points automatically on time over the free period.
  final bool autoSpend;

  /// Points earned since the start.
  final int total;
  final int friendsInvitedCount;

  @override
  bool operator ==(Object other) =>
      other is RewardsBalance &&
      other.contractName == contractName &&
      other.accountId == accountId &&
      other.balance == balance &&
      other.autoSpend == autoSpend &&
      other.total == total &&
      other.friendsInvitedCount == friendsInvitedCount;

  @override
  int get hashCode =>
      Object.hash(contractName, accountId, balance, autoSpend, total, friendsInvitedCount);
}

/// `nature` of a points movement (docs/api.md §7.4).
enum RewardNature {
  /// Credit of a rule; `reason` is the rule name.
  ruleAchieved('RULE_ACHIEVED'),

  /// Debit; `reason: REDUCTION`, `reference` = trip id.
  consumption('CONSUMPTION'),
  unknown('');

  const RewardNature(this.api);

  final String api;

  static RewardNature fromApi(String? v) =>
      values.firstWhere((e) => e.api == v, orElse: () => unknown);
}

/// One item of `GET /accounts/{id}/rewards/history` (docs/api.md §5.9).
final class RewardMovement {
  const RewardMovement({
    required this.id,
    this.accountRewardId,
    this.nature = RewardNature.unknown,
    this.direction = Direction.unknown,
    this.amount = 0,
    this.reason,
    this.reference,
    this.referenceType,
    this.readStatus,
    this.createdAt,
    this.updatedAt,
  });

  factory RewardMovement.fromJson(Json json) {
    final reference = json.str('reference');
    return RewardMovement(
      id: json.requiredStr('id'),
      accountRewardId: json.str('accountRewardId'),
      nature: RewardNature.fromApi(json.str('nature')),
      direction: Direction.fromApi(json.str('direction')),
      amount: json.integer('amount') ?? 0,
      reason: json.str('reason'),
      // A credit carries the string "null".
      reference: reference == null || reference == 'null' || reference.isEmpty ? null : reference,
      referenceType: json.str('referenceType'),
      readStatus: json.str('readStatus'),
      createdAt: json.day('createdAt'),
      updatedAt: json.day('updatedAt'),
    );
  }

  final String id;
  final String? accountRewardId;
  final RewardNature nature;
  final Direction direction;

  /// Points, always positive; see [signedAmount].
  final int amount;

  /// Rule name for a credit (`RATE_BIKE`...), `REDUCTION` for a debit.
  final String? reason;

  /// Trip id of a debit. A `RATE_BIKE` credit has none: it matches a trip
  /// only by time (credited 1 to 2 min after the rated trip ended).
  final String? reference;

  /// `TRIP` when [reference] is set.
  final String? referenceType;
  final String? readStatus;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  int get signedAmount => direction == Direction.debit ? -amount : amount;
}

/// `type` of a programme rule (docs/api.md §7.4).
enum RewardRuleType {
  /// Earns points.
  rule('RULE'),

  /// Prices something in points.
  valuation('VALUATION'),
  unknown('');

  const RewardRuleType(this.api);

  final String api;

  static RewardRuleType fromApi(String? v) =>
      values.firstWhere((e) => e.api == v, orElse: () => unknown);
}

/// `name` of a programme rule (docs/api.md §7.4).
enum RewardRuleName {
  startStationFull('START_STATION_FULL'),
  endStationEmpty('END_STATION_EMPTY'),
  tripBonus('TRIP_BONUS'),
  rateBike('RATE_BIKE'),
  startTripOverflow('START_TRIP_OVERFLOW'),
  migrateBonus('MIGRATE_BONUS'),

  /// Value of the points.
  currency('CURRENCY'),

  /// Price of the "Inviter un ami" ticket.
  promocode('PROMOCODE'),

  /// Price of a booking.
  bikeBooking('BIKE_BOOKING'),
  unknown('');

  const RewardRuleName(this.api);

  final String api;

  static RewardRuleName fromApi(String? v) =>
      values.firstWhere((e) => e.api == v, orElse: () => unknown);
}

/// One entry of `GET /rewards/configurations` (docs/api.md §5.9). Some
/// disabled entries carry no `id`.
final class RewardRule {
  const RewardRule({
    required this.name,
    required this.rawName,
    this.id,
    this.contractName,
    this.type = RewardRuleType.unknown,
    this.i18nKey,
    this.enabled = false,
    this.reward = 0,
  });

  factory RewardRule.fromJson(Json json) {
    final raw = json.requiredStr('name');
    return RewardRule(
      name: RewardRuleName.fromApi(raw),
      rawName: raw,
      id: json.str('id'),
      contractName: json.str('contractName'),
      type: RewardRuleType.fromApi(json.str('type')),
      i18nKey: json.str('i18nKey'),
      enabled: json.boolean('enable') ?? false,
      reward: json.integer('reward') ?? 0,
    );
  }

  final RewardRuleName name;
  final String rawName;
  final String? id;
  final String? contractName;
  final RewardRuleType type;
  final String? i18nKey;
  final bool enabled;

  /// Points earned (rule) or charged (valuation).
  final int reward;
}

/// The programme of a contract: its rules, looked up by name.
final class RewardsConfiguration {
  const RewardsConfiguration(this.rules);

  factory RewardsConfiguration.fromJson(Object? json) =>
      RewardsConfiguration(parseList(json, RewardRule.fromJson, 'rewards rule'));

  final List<RewardRule> rules;

  RewardRule? rule(RewardRuleName name) {
    for (final r in rules) {
      if (r.name == name) return r;
    }
    return null;
  }

  int? _enabledCost(RewardRuleName name) {
    final r = rule(name);
    return r != null && r.enabled ? r.reward : null;
  }

  /// Points a booking costs, or null when booking is not offered: the
  /// official app hides it when `BIKE_BOOKING` is absent or disabled.
  int? get bookingCost => _enabledCost(RewardRuleName.bikeBooking);

  /// Points the "Inviter un ami" ticket costs, or null when disabled.
  int? get promocodeCost => _enabledCost(RewardRuleName.promocode);

  /// Points a bike rating earns, or null when disabled.
  int? get rateBikeReward => _enabledCost(RewardRuleName.rateBike);
}

/// The answer of `POST .../rewards/consume/promocode`: the points are
/// debited at this point (docs/api.md §5.9). The ticket itself is then bought
/// with process `SHORT_TERM_SUBSCRIPTION_V2` using these values.
final class PromocodeReward {
  const PromocodeReward({
    required this.promoCode,
    this.offerId,
    this.badgeId,
    this.badgeType,
    this.rewardsSpent,
  });

  factory PromocodeReward.fromJson(Json json) => PromocodeReward(
    promoCode: json.requiredStr('promoCode'),
    offerId: json.integer('offerId'),
    badgeId: json.integer('badgeId'),
    badgeType: json.str('badgeType'),
    rewardsSpent: json.integer('rewardsSpent'),
  );

  final String promoCode;
  final int? offerId;
  final int? badgeId;
  final String? badgeType;
  final int? rewardsSpent;
}
