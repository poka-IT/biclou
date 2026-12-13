import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/error/failure.dart';
import '../../core/format.dart';
import '../../data/account/models/offer.dart';
import '../../domain/group_ride.dart';
import '../../domain/planner.dart';
import '../../domain/purchase.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/city.dart';
import '../../state/group_ride.dart';
import '../../state/offers.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/failure_view.dart';
import '../offers/card_flow.dart';

// Group rental (docs/api.md §6.7), in the friend colour: the switch that
// adds friends' bikes, and the card that gets a ticket for a friend.

/// "Un vélo pour un ami aussi": off, a single text button; on, the number
/// of friends' bikes with minus and plus.
class GroupToggle extends StatelessWidget {
  const GroupToggle({super.key, required this.riders, required this.onChanged});

  /// Bikes in all, the user's included.
  final int riders;

  /// Null while an unlock is on its way.
  final ValueChanged<int>? onChanged;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final change = onChanged;
    if (riders <= 1) {
      return Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: change == null ? null : () => change(2),
          style: TextButton.styleFrom(foregroundColor: Palette.friend),
          icon: const Icon(LucideIcons.userPlus, size: 18),
          label: Text(l.groupAddFriend),
        ),
      );
    }
    final friends = riders - 1;
    return Semantics(
      container: true,
      label: l.groupFriendsLabel(friends),
      child: Container(
        padding: const EdgeInsets.fromLTRB(Space.l, Space.xs, Space.xs, Space.xs),
        decoration: BoxDecoration(
          color: Palette.friendTint,
          borderRadius: BorderRadius.circular(Radii.card),
          border: Border.all(color: Palette.friend.withValues(alpha: 0.6)),
        ),
        child: Row(
          children: [
            const Icon(LucideIcons.users, size: 18, color: Palette.friend),
            const SizedBox(width: Space.s),
            Expanded(
              child: ExcludeSemantics(
                child: Text(
                  l.groupFriendsAfter(friends),
                  style: TextStyles.bodyStrong.copyWith(color: Palette.friend),
                ),
              ),
            ),
            IconButton(
              onPressed: change == null ? null : () => change(riders - 1),
              tooltip: l.groupLess,
              icon: const Icon(LucideIcons.minus, size: 18, color: Palette.text),
            ),
            IconButton(
              onPressed: change == null || riders >= maxRiders ? null : () => change(riders + 1),
              tooltip: l.groupMore,
              icon: const Icon(LucideIcons.plus, size: 18, color: Palette.text),
            ),
          ],
        ),
      ),
    );
  }
}

/// What pays for the friend's bike: a ticket already on the account, or
/// one to get with points or the card, in one tap and one confirmation.
class FriendTicketCard extends ConsumerWidget {
  const FriendTicketCard({super.key, required this.contract, required this.ticket});

  final String contract;
  final AsyncValue<FriendTicket?>? ticket;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final brand = ref.watch(currentContractProvider)?.displayName;
    final async = ticket;
    final t = async?.value;
    if (t == null) {
      if (async != null && async.hasError) {
        return FailureBanner(
          failure: AppFailure.from(async.error!),
          brand: brand,
          onRetry: () => ref.invalidate(friendTicketViewProvider(contract)),
        );
      }
      return const _FriendFrame(child: LinearProgressIndicator(color: Palette.friend));
    }
    if (t.ready) {
      return _FriendFrame(
        child: Row(
          children: [
            const Icon(LucideIcons.ticketCheck, color: Palette.friend),
            const SizedBox(width: Space.m),
            Expanded(child: Text(l.groupTicketReady, style: TextStyles.bodyStrong)),
          ],
        ),
      );
    }
    final offer = t.offer;
    final points = ref.watch(friendPointsTicketProvider);
    final purchase = offer == null ? null : ref.watch(purchaseFlowProvider(offer.id));
    final busy =
        points is FriendPointsWorking ||
        purchase is PurchaseQuoting ||
        purchase is PurchaseSending ||
        purchase is PurchaseVerifying;
    return _FriendFrame(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.groupTicketTitle, style: TextStyles.bodyStrong),
          const SizedBox(height: Space.xs),
          Text(l.groupTicketBody, style: TextStyles.secondary),
          const SizedBox(height: Space.m),
          if (t.nothingOffered)
            Text(l.groupTicketNone, style: TextStyles.secondary.copyWith(color: Palette.warning)),
          if (t.canUsePoints)
            FilledButton.icon(
              onPressed: busy ? null : () => _usePoints(context, ref, t.pointsCost!),
              style: FilledButton.styleFrom(
                backgroundColor: Palette.friend,
                foregroundColor: Palette.friendInk,
              ),
              icon: const Icon(LucideIcons.gift, size: 20),
              label: Text(l.groupTicketPoints(t.pointsCost!)),
            ),
          if (offer != null) ...[
            if (t.canUsePoints) const SizedBox(height: Space.s),
            _buyButton(context, ref, l, offer, primary: !t.canUsePoints, busy: busy),
          ],
          if (t.pointsCost != null && (t.pointsMissing ?? 0) > 0) ...[
            const SizedBox(height: Space.s),
            Text(
              l.groupTicketPointsMissing(t.pointsCost!, t.pointsMissing!),
              style: TextStyles.secondary,
            ),
          ],
          ..._outcome(context, l, brand, points, purchase),
        ],
      ),
    );
  }

  Widget _buyButton(
    BuildContext context,
    WidgetRef ref,
    L10n l,
    Offer offer, {
    required bool primary,
    required bool busy,
  }) {
    final label = Text(l.groupTicketBuy(Fmt.money(offer.price)));
    const icon = Icon(LucideIcons.creditCard, size: 20);
    void onTap() => _buy(context, ref, offer);
    if (primary) {
      return FilledButton.icon(
        onPressed: busy ? null : onTap,
        style: FilledButton.styleFrom(
          backgroundColor: Palette.friend,
          foregroundColor: Palette.friendInk,
        ),
        icon: busy
            ? const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2, color: Palette.friendInk),
              )
            : icon,
        label: label,
      );
    }
    return OutlinedButton.icon(
      onPressed: busy ? null : onTap,
      style: OutlinedButton.styleFrom(
        foregroundColor: Palette.friend,
        side: const BorderSide(color: Palette.friend),
      ),
      icon: icon,
      label: label,
    );
  }

  List<Widget> _outcome(
    BuildContext context,
    L10n l,
    String? brand,
    FriendPoints points,
    PurchaseState? purchase,
  ) {
    Widget note(String text, {Color color = Palette.text2}) => Padding(
      padding: const EdgeInsets.only(top: Space.s),
      child: Text(text, style: TextStyles.secondary.copyWith(color: color)),
    );
    return [
      if (points case FriendPointsFailed(:final failure))
        Padding(
          padding: const EdgeInsets.only(top: Space.s),
          child: FailureBanner(failure: failure, brand: brand),
        ),
      if (points case FriendPointsStuck(:final code))
        note(
          code == null ? l.groupPointsStuck : l.groupPointsStuckCode(code),
          color: Palette.warning,
        ),
      if (purchase case PurchaseQuoteFailed(:final failure) || PurchaseRefused(:final failure))
        Padding(
          padding: const EdgeInsets.only(top: Space.s),
          child: FailureBanner(failure: failure, brand: brand),
        ),
      if (purchase is PurchaseVerifying || purchase is PurchaseUnsettled)
        note(l.groupPurchaseChecking, color: Palette.warning),
      if (purchase is PurchaseRefuted) note(l.groupPurchaseRefuted),
    ];
  }

  Future<void> _usePoints(BuildContext context, WidgetRef ref, int cost) async {
    final l = L10n.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.groupPointsConfirmTitle(cost)),
        content: Text(l.groupPointsConfirmBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l.cancel)),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l.groupPointsConfirm)),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    await ref.read(friendPointsTicketProvider.notifier).run(browserInfoOf(context));
  }

  /// Asks the price, confirms it with the user, then buys one ticket with
  /// the registered card (docs/api.md §6.5). Sent once.
  Future<void> _buy(BuildContext context, WidgetRef ref, Offer offer) async {
    final l = L10n.of(context);
    final flow = ref.read(purchaseFlowProvider(offer.id).notifier);
    final card = await ref.read(paymentMethodInfoProvider.future).catchError((_) => null);
    if (!context.mounted) return;
    if (card == null || !card.isValid) {
      await startCardRegistration(context, ref, ref.read(currentContractProvider));
      return;
    }
    await flow.quote(offer, 1);
    if (!context.mounted) return;
    final quoted = ref.read(purchaseFlowProvider(offer.id));
    if (quoted is! PurchaseQuoted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.groupBuyConfirmTitle(Fmt.money(quoted.total))),
        content: Text(l.groupBuyConfirmBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l.cancel)),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l.groupBuy)),
        ],
      ),
    );
    if (!context.mounted) return;
    if (ok != true) {
      ref.invalidate(purchaseFlowProvider(offer.id));
      return;
    }
    // On success the flow refreshes the tickets, and the card turns ready.
    await flow.pay(offer, browserInfoOf(context));
  }
}

class _FriendFrame extends StatelessWidget {
  const _FriendFrame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(Space.l),
    decoration: BoxDecoration(
      color: Palette.card,
      borderRadius: BorderRadius.circular(Radii.card),
      border: Border.all(color: Palette.friend.withValues(alpha: 0.6)),
    ),
    child: child,
  );
}
