import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/error/failure.dart';
import '../../data/account/models/account.dart';
import '../../data/account/models/payment.dart';
import '../../data/contract/contract.dart';
import '../../domain/account_rewards.dart';
import '../../domain/account_summary.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/account.dart';
import '../../state/account_bookmarks.dart';
import '../../state/account_home.dart';
import '../../state/account_rewards.dart';
import '../../state/city.dart';
import '../../state/offers.dart';
import '../../state/session.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/chips.dart';
import '../../ui/widgets/failure_view.dart';
import '../../ui/widgets/layout.dart';
import '../../ui/widgets/sign_in_required.dart';
import '../city/switch_city.dart';
import 'widgets.dart';

/// Root of the account tab (mockup 07 "Compte"): identity, points, current
/// plan, and the menus. Signed out: the sign-in prompt and the menus that
/// need no account.
class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final contract = ref.watch(currentContractProvider);
    final brand = brandOr(l, contract?.displayName);
    final session = ref.watch(sessionControllerProvider);
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(accountProfileProvider);
            ref.invalidate(rewardsBalanceControllerProvider);
            ref.invalidate(currentPlanProvider);
            ref.invalidate(paymentMethodInfoProvider);
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(Space.page, Space.l, Space.page, Space.xxxl),
            children: [
              switch (session) {
                SignedIn() => const _Identity(),
                _ => ScreenHeader(title: l.accountTitle, padding: EdgeInsets.zero),
              },
              const SizedBox(height: Space.xl),
              switch (session) {
                SessionUnknown() => const Padding(
                  padding: EdgeInsets.all(Space.xxxl),
                  child: Center(child: CircularProgressIndicator()),
                ),
                SignedOut() =>
                  contract != null && !contract.supportsAccounts
                      ? EmptyState(
                          icon: LucideIcons.map,
                          title: l.loginMapOnlyTitle(contract.cityName),
                          body: l.loginMapOnlyBody(brand),
                        )
                      : SignInRequired(brand: brand),
                SignedIn() => _Summary(contract: contract),
              },
              const _OtherCities(),
              if (session is SignedIn) ...[
                AccountSection(l.accountSectionActivity),
                InfoList(
                  children: [
                    MenuRow(
                      icon: LucideIcons.clock,
                      title: l.accountTrips,
                      onTap: () => context.go('/activity'),
                    ),
                    MenuRow(
                      icon: LucideIcons.chartColumn,
                      title: l.accountStats,
                      onTap: () => context.go('/activity/stats'),
                    ),
                    const _PaymentRow(),
                  ],
                ),
              ],
              AccountSection(l.accountSectionSettings),
              InfoList(
                children: [
                  if (session is SignedIn) ...[
                    const _BookmarksRow(),
                    MenuRow(
                      icon: LucideIcons.user,
                      title: l.accountProfile,
                      onTap: () => context.push('/account/profile'),
                    ),
                  ],
                  MenuRow(
                    icon: LucideIcons.slidersHorizontal,
                    title: l.accountPreferences,
                    onTap: () => context.push('/account/settings'),
                  ),
                  MenuRow(
                    icon: LucideIcons.circleHelp,
                    title: l.accountHelp,
                    onTap: () => context.push('/account/help'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The other cities the user is signed in to, one tap away: the tap shows
/// that city and its account at once, with no login. Nothing when the city
/// on screen is the only one.
class _OtherCities extends ConsumerWidget {
  const _OtherCities();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final others = ref.watch(citySessionsProvider).others(ref.watch(cityChoiceProvider));
    if (others.isEmpty) return const SizedBox.shrink();
    final contracts = ref.watch(contractsProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AccountSection(l.accountSectionOtherCities),
        InfoList(
          children: [
            for (final name in others.map((s) => s.contract).toList()..sort())
              _CityRow(name: name, contract: contracts?.firstWhereOrNull((c) => c.name == name)),
          ],
        ),
      ],
    );
  }
}

class _CityRow extends ConsumerWidget {
  const _CityRow({required this.name, required this.contract});

  final String name;

  /// Null until the contracts are read.
  final Contract? contract;

  @override
  Widget build(BuildContext context, WidgetRef ref) => MenuRow(
    key: Key('account.city.$name'),
    icon: LucideIcons.mapPin,
    title: contract?.displayName ?? name,
    subtitle: contract?.cityName,
    onTap: () => switchCity(ref, name),
  );
}

/// Avatar, name and seniority (mockup 07, top).
class _Identity extends ConsumerWidget {
  const _Identity();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final profile = ref.watch(accountProfileProvider).value;
    final name = [
      profile?.firstName,
      profile?.lastName,
    ].whereType<String>().where((s) => s.trim().isNotEmpty).join(' ');
    final since = profile?.createdAt;
    return Row(
      children: [
        ExcludeSemantics(
          child: Container(
            width: 64,
            height: 64,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Color.alphaBlend(Palette.brick.withValues(alpha: 0.18), Palette.card),
              shape: BoxShape.circle,
            ),
            child: Text(
              initials(profile?.firstName, profile?.lastName, profile?.email),
              style: TextStyles.figureSmall.copyWith(color: Palette.brickLight),
            ),
          ),
        ),
        const SizedBox(width: Space.l),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  name.isEmpty ? l.accountTitle : name,
                  style: TextStyles.section.copyWith(fontSize: 24),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (since != null) ...[
                const SizedBox(height: 2),
                Text(
                  l.accountMemberSince(monthYear(since)),
                  style: TextStyles.secondary.copyWith(fontSize: 15),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Points and plan cards, the invite banner; or the profile's failure.
class _Summary extends ConsumerWidget {
  const _Summary({required this.contract});

  final Contract? contract;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final profile = ref.watch(accountProfileProvider);
    if (profile.hasError && !profile.hasValue) {
      return FailureView(
        failure: AppFailure.from(profile.error!),
        brand: contract?.displayName,
        onRetry: () => ref.invalidate(accountProfileProvider),
      );
    }
    final c = contract;
    final program = c == null ? null : ref.watch(rewardsProgramProvider(c.name)).value;
    final friendCost = program?.promocodeCost;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (profile.value case final Account a when !a.isComplete && a.completion != null) ...[
          TintedBanner(
            icon: LucideIcons.userPen,
            title: l.accountProfileIncomplete,
            color: Palette.warning,
            onTap: () => context.push('/account/profile'),
          ),
          const SizedBox(height: Space.m),
        ],
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _PointsCard(contract: contract)),
              const SizedBox(width: Space.m),
              const Expanded(child: _PlanCard()),
            ],
          ),
        ),
        if (friendCost != null) ...[
          const SizedBox(height: Space.m),
          TintedBanner(
            icon: LucideIcons.gift,
            title: l.accountInviteBannerTitle,
            subtitle: l.accountInviteBannerBody(friendCost),
            trailing: const Icon(LucideIcons.chevronRight, color: Palette.brickLight),
            onTap: () => context.push('/account/rewards'),
          ),
        ],
      ],
    );
  }
}

class _PointsCard extends ConsumerWidget {
  const _PointsCard({required this.contract});

  final Contract? contract;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final balance = ref.watch(rewardsBalanceControllerProvider);
    final c = contract;
    final program = c == null ? null : ref.watch(rewardsProgramProvider(c.name)).value;
    final points = balance.value?.balance;
    final progress = points == null ? null : pointsProgress(points, program);
    final next = progress?.next;
    return AppCard(
      onTap: () => context.push('/account/rewards'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(LucideIcons.star, size: 20, color: Palette.electric),
          const SizedBox(height: Space.m),
          if (points == null)
            balance.isLoading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(l.accountRewardsTitle, style: TextStyles.bodyStrong)
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text('$points', style: TextStyles.figure),
                const SizedBox(width: Space.xs),
                Flexible(
                  child: Text(
                    l.accountPointsUnit(points),
                    style: TextStyles.secondary.copyWith(fontSize: 15),
                  ),
                ),
              ],
            ),
          if (progress?.fraction case final double f) ...[
            const SizedBox(height: Space.m),
            ClipRRect(
              borderRadius: BorderRadius.circular(Radii.chip),
              child: LinearProgressIndicator(value: f, minHeight: 6, color: Palette.electric),
            ),
          ],
          if (progress != null && progress.milestones.isNotEmpty) ...[
            const SizedBox(height: Space.s),
            Text(switch (next?.goal) {
              null => l.accountPointsEnough,
              PointsGoal.booking => l.accountPointsToBooking(progress.remaining!),
              PointsGoal.friendTicket => l.accountPointsToFriend(progress.remaining!),
            }, style: TextStyles.secondary),
          ],
        ],
      ),
    );
  }
}

class _PlanCard extends ConsumerWidget {
  const _PlanCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final plan = ref.watch(currentPlanProvider);
    final value = plan.value;
    return AppCard(
      onTap: () => context.go('/offers'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(LucideIcons.ticket, size: 20, color: Palette.brickLight),
          const SizedBox(height: Space.m),
          if (plan.isLoading && !plan.hasValue)
            const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
          else if (value == null) ...[
            Text(l.accountPlanNone, style: TextStyles.bodyStrong.copyWith(fontSize: 17)),
            const SizedBox(height: Space.xs),
            Text(
              l.accountPlanNoneAction,
              style: TextStyles.secondary.copyWith(color: Palette.brickLight),
            ),
          ] else ...[
            Text(
              value.title ?? l.accountPlanUnnamed,
              style: TextStyles.bodyStrong.copyWith(fontSize: 17),
            ),
            if (value.validUntil != null) ...[
              const SizedBox(height: Space.xs),
              Text(l.accountPlanUntil(longDate(value.validUntil!)), style: TextStyles.secondary),
            ],
            const SizedBox(height: Space.s),
            value.active
                ? StateChip(l.accountPlanActive, tone: ChipTone.success)
                : StateChip(l.accountPlanLocked, tone: ChipTone.danger),
          ],
        ],
      ),
    );
  }
}

/// The card on file, changed from the offers tab (its payment block).
class _PaymentRow extends ConsumerWidget {
  const _PaymentRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final card = ref.watch(paymentMethodInfoProvider).value;
    final last4 = card?.cardLast4;
    return MenuRow(
      icon: LucideIcons.creditCard,
      title: l.accountPayment,
      value: switch (card) {
        null => null,
        PaymentMethodInfo(isValid: true) when last4 != null => l.offersCardMasked(last4),
        // A valid method without card number: a SEPA mandate, a partner.
        PaymentMethodInfo(isValid: true) => l.accountPaymentOk,
        PaymentMethodInfo(maskedCardNumber: null) => l.accountPaymentNone,
        _ => l.offersCardInvalid,
      },
      onTap: () => context.go('/offers'),
    );
  }
}

class _BookmarksRow extends ConsumerWidget {
  const _BookmarksRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final count = ref.watch(stationBookmarksProvider).value?.length;
    return MenuRow(
      icon: LucideIcons.heart,
      title: l.accountBookmarks,
      value: count == null || count == 0 ? null : '$count',
      onTap: () => context.push('/account/bookmarks'),
    );
  }
}
