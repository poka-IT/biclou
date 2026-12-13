import '../data/account/models/rewards.dart';

/// What points buy (docs/api.md §7.4, valuations).
enum PointsGoal {
  /// Booking a bike for 15 minutes (`BIKE_BOOKING`).
  booking,

  /// A "1 trajet" ticket for a friend (`PROMOCODE`).
  friendTicket,
}

final class PointsMilestone {
  const PointsMilestone({required this.goal, required this.cost, required this.reached});

  final PointsGoal goal;
  final int cost;
  final bool reached;
}

/// The balance against what points buy: the bar of the rewards card.
final class PointsProgress {
  const PointsProgress({required this.balance, required this.milestones});

  final int balance;

  /// Enabled goals, cheapest first.
  final List<PointsMilestone> milestones;

  /// The cheapest goal not reached yet.
  PointsMilestone? get next {
    for (final m in milestones) {
      if (!m.reached) return m;
    }
    return null;
  }

  /// Points missing for [next].
  int? get remaining => next == null ? null : next!.cost - balance;

  /// Share of the bar, against the dearest goal; null without any goal.
  double? get fraction {
    if (milestones.isEmpty) return null;
    final top = milestones.last.cost;
    if (top <= 0) return 1.0;
    return (balance / top).clamp(0.0, 1.0);
  }
}

/// [balance] against the goals [config] enables.
PointsProgress pointsProgress(int balance, RewardsConfiguration? config) {
  final b = balance < 0 ? 0 : balance;
  final goals = <(PointsGoal, int)>[
    if (config?.bookingCost case final int c) (PointsGoal.booking, c),
    if (config?.promocodeCost case final int c) (PointsGoal.friendTicket, c),
  ]..sort((x, y) => x.$2.compareTo(y.$2));
  return PointsProgress(
    balance: b,
    milestones: [
      for (final (goal, cost) in goals) PointsMilestone(goal: goal, cost: cost, reached: b >= cost),
    ],
  );
}

/// The enabled rules that earn points, largest reward first.
List<RewardRule> earningRules(RewardsConfiguration config) {
  final rules = [
    for (final r in config.rules)
      if (r.type == RewardRuleType.rule && r.enabled && r.reward > 0) r,
  ];
  // Stable on equal rewards: the programme's order is kept.
  return [
    for (final (_, r)
        in (rules.indexed.toList()..sort((a, b) {
          final byReward = b.$2.reward.compareTo(a.$2.reward);
          return byReward != 0 ? byReward : a.$1.compareTo(b.$1);
        })))
      r,
  ];
}

/// Cents one point is worth when spent on time over the free period
/// (`CURRENCY`), or null when disabled.
int? pointValueCents(RewardsConfiguration config) {
  final r = config.rule(RewardRuleName.currency);
  return r != null && r.enabled ? r.reward : null;
}
