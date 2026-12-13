import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/error/failure.dart';
import '../../core/format.dart';
import '../../data/account/models/common.dart';
import '../../data/account/models/content.dart';
import '../../data/account/models/rewards.dart';
import '../../data/api/api_client.dart';
import '../../data/contract/contract.dart';
import '../../domain/account_rewards.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/account_rewards.dart';
import '../../state/city.dart';
import '../../state/group_ride.dart';
import '../../ui/failure_text.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/chips.dart';
import '../../ui/widgets/failure_view.dart';
import '../../ui/widgets/layout.dart';
import '../offers/card_flow.dart';
import 'widgets.dart';

/// Points and referral (mockup 10): balance against what points buy, how
/// to earn them, auto-spend, the "inviter un ami" code, the history.
class RewardsScreen extends ConsumerWidget {
  const RewardsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final contract = ref.watch(currentContractProvider);
    final brand = brandOr(l, contract?.displayName);
    return AccountPage(
      title: l.accountRewardsTitle,
      actions: [
        RoundIconButton(
          icon: LucideIcons.circleHelp,
          tooltip: l.accountRewardsHelp,
          onTap: () => context.push('/account/help/faq/${FaqTopic.rewards.api}'),
        ),
      ],
      children: [
        AccountGate(
          brand: brand,
          builder: (_) => contract == null ? const SizedBox.shrink() : _Body(contract: contract),
        ),
      ],
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.contract});

  final Contract contract;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final balance = ref.watch(rewardsBalanceControllerProvider);
    final program = ref.watch(rewardsProgramProvider(contract.name));
    final b = balance.value;
    if (b == null) {
      if (balance.hasError) {
        return FailureView(
          failure: AppFailure.from(balance.error!),
          brand: contract.displayName,
          onRetry: () => ref.invalidate(rewardsBalanceControllerProvider),
        );
      }
      return const Padding(
        padding: EdgeInsets.all(Space.xxxl),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final config = program.value;
    final progress = pointsProgress(b.balance, config);
    final rules = config == null ? const <RewardRule>[] : earningRules(config);
    final cents = config == null ? null : pointValueCents(config);
    final bookingCost = config?.bookingCost;
    final friendCost = config?.promocodeCost;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _BalanceCard(balance: b, progress: progress),
        if (program.hasError && config == null) ...[
          const SizedBox(height: Space.m),
          FailureBanner(
            failure: AppFailure.from(program.error!),
            brand: contract.displayName,
            onRetry: () => ref.invalidate(rewardsProgramProvider(contract.name)),
          ),
        ],
        if (rules.isNotEmpty) ...[
          AccountSection(l.accountRewardsEarn),
          InfoList(
            children: [
              for (final r in rules)
                MenuRowWithTile(
                  tile: IconTile(text: l.accountPointsGain(r.reward), color: Palette.electric),
                  title: _ruleTitle(l, r.name),
                  subtitle: _ruleHint(l, r.name),
                ),
            ],
          ),
        ],
        if (cents != null || bookingCost != null || friendCost != null) ...[
          AccountSection(l.accountRewardsSpend),
          InfoList(
            children: [
              if (cents != null) _AutoSpendRow(balance: b, cents: cents),
              if (bookingCost != null)
                MenuRowWithTile(
                  tile: const IconTile(icon: LucideIcons.bike),
                  title: l.accountBookingCost(contract.bookingDuration.inMinutes),
                  subtitle: l.accountBookingCostHint,
                  trailing: ValuePill(l.accountPointsCost(bookingCost)),
                ),
              if (friendCost != null)
                MenuRowWithTile(
                  tile: const IconTile(icon: LucideIcons.gift),
                  title: l.accountFriendCost,
                  subtitle: l.accountFriendCostHint,
                  trailing: ValuePill(l.accountPointsCost(friendCost)),
                ),
            ],
          ),
        ],
        if (friendCost != null) ...[
          const SizedBox(height: Space.xl),
          _InviteCard(contract: contract, balance: b.balance, cost: friendCost),
        ],
        AccountSection(l.accountHistory),
        const _History(),
      ],
    );
  }
}

String _ruleTitle(L10n l, RewardRuleName name) => switch (name) {
  RewardRuleName.startStationFull => l.accountRuleStartFull,
  RewardRuleName.endStationEmpty => l.accountRuleEndEmpty,
  RewardRuleName.rateBike => l.accountRuleRateBike,
  RewardRuleName.tripBonus => l.accountRuleTripBonus,
  _ => l.accountRuleOther,
};

String? _ruleHint(L10n l, RewardRuleName name) => switch (name) {
  RewardRuleName.startStationFull => l.accountRuleStartFullHint,
  RewardRuleName.endStationEmpty => l.accountRuleEndEmptyHint,
  RewardRuleName.rateBike => l.accountRuleRateBikeHint,
  _ => null,
};

/// A row whose leading tile is given (a figure rather than an icon).
class MenuRowWithTile extends StatelessWidget {
  const MenuRowWithTile({
    super.key,
    required this.tile,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  final Widget tile;
  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 64),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.l, vertical: Space.s),
      child: Row(
        children: [
          tile,
          const SizedBox(width: Space.l),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title, style: TextStyles.bodyStrong.copyWith(fontSize: 16)),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(subtitle!, style: TextStyles.secondary),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: Space.s), trailing!],
        ],
      ),
    ),
  );
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.balance, required this.progress});

  final RewardsBalance balance;
  final PointsProgress progress;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final reached = progress.milestones.where((m) => m.reached).lastOrNull;
    final next = progress.next;
    String reachedText(PointsMilestone m) => switch (m.goal) {
      PointsGoal.booking => l.accountRewardsBookingReached(m.cost),
      PointsGoal.friendTicket => l.accountRewardsFriendReached(m.cost),
    };
    String nextText(PointsMilestone m) => switch (m.goal) {
      PointsGoal.booking => l.accountRewardsBookingAt(m.cost),
      PointsGoal.friendTicket => l.accountRewardsFriendAt(m.cost),
    };
    return AppCard(
      padding: const EdgeInsets.all(Space.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.accountRewardsBalance, style: TextStyles.body.copyWith(color: Palette.text2)),
          const SizedBox(height: Space.xs),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '${balance.balance}',
                key: const Key('rewards.balance'),
                style: TextStyles.figure.copyWith(fontSize: 64, color: Palette.electric),
              ),
              const SizedBox(width: Space.s),
              Text(
                l.accountPointsUnit(balance.balance),
                style: TextStyles.figureSmall.copyWith(color: Palette.text2),
              ),
            ],
          ),
          if (progress.fraction case final double f) ...[
            const SizedBox(height: Space.l),
            ClipRRect(
              borderRadius: BorderRadius.circular(Radii.chip),
              child: LinearProgressIndicator(value: f, minHeight: 8, color: Palette.electric),
            ),
            const SizedBox(height: Space.s),
            Row(
              children: [
                if (reached != null) ...[
                  const Icon(LucideIcons.check, size: 16, color: Palette.success),
                  const SizedBox(width: Space.xs),
                  Flexible(
                    child: Text(
                      reachedText(reached),
                      style: TextStyles.secondary.copyWith(color: Palette.success),
                    ),
                  ),
                ],
                const Spacer(),
                if (next != null) Text(nextText(next), style: TextStyles.secondary),
              ],
            ),
          ],
          const SizedBox(height: Space.m),
          Text(l.accountRewardsTotal(balance.total), style: TextStyles.secondary),
        ],
      ),
    );
  }
}

class _AutoSpendRow extends ConsumerWidget {
  const _AutoSpendRow({required this.balance, required this.cents});

  final RewardsBalance balance;
  final int cents;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    Future<void> set(bool on) async {
      final messenger = ScaffoldMessenger.of(context);
      final r = await ref.read(rewardsBalanceControllerProvider.notifier).setAutoSpend(on);
      if (!context.mounted) return;
      switch (r) {
        case WriteOk():
          messenger.showSnackBar(
            SnackBar(content: Text(on ? l.accountAutoSpendOn : l.accountAutoSpendOff)),
          );
        case WriteFailed(:final failure):
          showFailureSnack(context, failure);
      }
    }

    return MergeSemantics(
      child: MenuRowWithTile(
        tile: const IconTile(icon: LucideIcons.clock),
        title: l.accountAutoSpend,
        subtitle: l.accountAutoSpendHint(cents),
        trailing: Switch(
          key: const Key('rewards.autoSpend'),
          value: balance.autoSpend,
          onChanged: set,
        ),
      ),
    );
  }
}

class _InviteCard extends ConsumerWidget {
  const _InviteCard({required this.contract, required this.balance, required this.cost});

  final Contract contract;
  final int balance;
  final int cost;

  Future<void> _invite(BuildContext context, WidgetRef ref) async {
    final l = L10n.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.accountInviteConfirmTitle(cost)),
        content: Text(l.accountInviteConfirmBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l.cancel)),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.accountInviteConfirm),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    // Points to code, then code to a ticket on this account (docs/api.md
    // §6.7): nothing goes to the friend, the ticket releases their bike.
    final flow = ref.read(friendPointsTicketProvider.notifier);
    await flow.run(browserInfoOf(context));
    if (!context.mounted) return;
    switch (ref.read(friendPointsTicketProvider)) {
      case FriendPointsDone():
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.accountInviteDone)));
      case FriendPointsFailed(:final failure):
        showFailureSnack(context, failure, brand: contract.displayName);
      case FriendPointsStuck(:final failure, :final code):
        final text = describeFailure(l, failure, brand: contract.displayName);
        await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(text.title),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SelectableText(
                  code == null ? l.accountInviteUncertain : l.groupPointsStuckCode(code),
                ),
                const SizedBox(height: Space.m),
                FailureRef(failure: failure),
              ],
            ),
            actions: [FilledButton(onPressed: () => Navigator.pop(context), child: Text(l.ok))],
          ),
        );
      case FriendPointsIdle() || FriendPointsWorking():
    }
    flow.reset();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final missing = cost - balance;
    final busy = ref.watch(friendPointsTicketProvider) is FriendPointsWorking;
    return AppCard(
      color: Palette.field,
      padding: const EdgeInsets.all(Space.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconTile(
                icon: LucideIcons.gift,
                color: Palette.brickLight,
                background: Color.alphaBlend(Palette.brick.withValues(alpha: 0.2), Palette.card),
              ),
              const SizedBox(width: Space.l),
              Expanded(
                child: Text(
                  l.accountInviteTitle,
                  style: TextStyles.rowTitle.copyWith(fontSize: 20),
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.m),
          Text(l.accountInviteBody(cost), style: TextStyles.body.copyWith(color: Palette.text2)),
          const SizedBox(height: Space.l),
          FilledButton.icon(
            key: const Key('rewards.invite'),
            onPressed: missing > 0 || busy ? null : () => _invite(context, ref),
            icon: const Icon(LucideIcons.gift, size: 18),
            label: Text(l.accountInviteAction(cost)),
          ),
          if (missing > 0) ...[
            const SizedBox(height: Space.s),
            Text(
              l.accountInviteMissing(missing),
              style: TextStyles.secondary,
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }
}

class _History extends ConsumerWidget {
  const _History();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final history = ref.watch(rewardsHistoryProvider);
    final page = history.value;
    if (page == null) {
      if (history.hasError) {
        return FailureBanner(
          failure: AppFailure.from(history.error!),
          onRetry: () => ref.invalidate(rewardsHistoryProvider),
        );
      }
      return const Padding(
        padding: EdgeInsets.all(Space.xl),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (page.items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: Space.xs, vertical: Space.s),
        child: Text(l.accountHistoryEmpty, style: TextStyles.secondary),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InfoList(children: [for (final m in page.items) _MovementRow(movement: m)]),
        if (!page.complete) ...[
          const SizedBox(height: Space.s),
          Center(
            child: TextButton(
              onPressed: () async {
                try {
                  await ref.read(rewardsHistoryProvider.notifier).loadMore();
                } catch (e, st) {
                  if (context.mounted) {
                    showFailureSnack(context, AppFailure.from(e, st, 'rewards.history'));
                  }
                }
              },
              child: Text(l.accountHistoryMore),
            ),
          ),
        ],
      ],
    );
  }
}

class _MovementRow extends StatelessWidget {
  const _MovementRow({required this.movement});

  final RewardMovement movement;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final m = movement;
    final reason = m.reason;
    final title = switch (m.nature) {
      RewardNature.ruleAchieved => _ruleTitle(l, RewardRuleName.fromApi(reason)),
      _ when reason == 'REDUCTION' => l.accountMoveReduction,
      _ when reason == RewardRuleName.promocode.api => l.accountMovePromocode,
      _ when reason == RewardRuleName.bikeBooking.api => l.accountMoveBooking,
      _ => l.accountMoveOther,
    };
    final credit = m.direction != Direction.debit;
    final when = m.createdAt;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Space.l, vertical: Space.s),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title, style: TextStyles.body),
                  if (when != null) Text(Fmt.day(when), style: TextStyles.secondary),
                ],
              ),
            ),
            StateChip(
              credit ? l.accountPointsGain(m.amount) : l.accountPointsLoss(m.amount),
              tone: credit ? ChipTone.success : ChipTone.neutral,
            ),
          ],
        ),
      ),
    );
  }
}
