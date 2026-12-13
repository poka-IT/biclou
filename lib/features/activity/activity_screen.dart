import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/activity.dart';
import '../../state/city.dart';
import '../../state/offers.dart';
import '../../state/session.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/chips.dart' show AppCard;
import '../../ui/widgets/layout.dart';
import '../../ui/widgets/sign_in_required.dart';
import 'invoices_list.dart';
import 'trips_list.dart';
import 'widgets.dart';

enum ActivityTab { trips, invoices }

/// The activity tab (mockup "Activité · trajets et factures"): what is due,
/// the trips by day, the invoices and receipts.
class ActivityScreen extends ConsumerStatefulWidget {
  const ActivityScreen({super.key, required this.contract});

  final String contract;

  @override
  ConsumerState<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends ConsumerState<ActivityScreen> {
  ActivityTab _tab = ActivityTab.trips;

  bool _onScroll(ScrollNotification n) {
    if (_tab == ActivityTab.trips && n.metrics.extentAfter < 600) {
      final view = ref.read(tripsViewProvider);
      if (view != null && view.canLoadMore) {
        unawaited(ref.read(tripHistoryPagesProvider.notifier).loadMore());
      }
    }
    return false;
  }

  Future<void> _refresh() async {
    ref
      ..invalidate(tripHistoryPagesProvider)
      ..invalidate(tripSalesProvider)
      ..invalidate(accountBalanceProvider)
      ..invalidate(paymentMethodInfoProvider)
      ..invalidate(accountTransactionsProvider)
      ..invalidate(periodReceiptListProvider);
    try {
      await ref.read(tripHistoryPagesProvider.future);
    } catch (_) {
      // Shown by the list.
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(activityCacheJanitorProvider);
    final l = L10n.of(context);
    final signedIn = ref.watch(accountKeyProvider) != null;
    final contract = ref.watch(currentContractProvider);
    final brand = contract?.displayName ?? widget.contract;
    final currency = contract?.currency ?? 'EUR';
    final header = ScreenHeader(
      title: l.activityTitle,
      actions: [
        if (signedIn)
          RoundIconButton(
            icon: LucideIcons.chartColumn,
            tooltip: l.activityStatsTooltip,
            onTap: () => context.push('/activity/stats'),
          ),
      ],
    );
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: !signedIn
            ? ListView(
                children: [
                  header,
                  SignInRequired(brand: brand),
                ],
              )
            : RefreshIndicator(
                onRefresh: _refresh,
                child: NotificationListener<ScrollNotification>(
                  onNotification: _onScroll,
                  child: CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      SliverToBoxAdapter(child: header),
                      SliverToBoxAdapter(child: _DueCard(currency: currency)),
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(Space.page, Space.l, Space.page, 0),
                          child: SegmentedPills<ActivityTab>(
                            segments: [
                              (ActivityTab.trips, l.activityTabTrips),
                              (ActivityTab.invoices, l.activityTabInvoices),
                            ],
                            selected: _tab,
                            onChanged: (t) => setState(() => _tab = t),
                          ),
                        ),
                      ),
                      switch (_tab) {
                        ActivityTab.trips => TripsSliver(
                          contract: widget.contract,
                          currency: currency,
                          brand: brand,
                        ),
                        ActivityTab.invoices => InvoicesSliver(
                          contract: widget.contract,
                          currency: currency,
                          brand: brand,
                        ),
                      },
                      const SliverToBoxAdapter(child: SizedBox(height: Space.xxxl)),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}

/// "À régler sur la prochaine facture": shown only when something is due.
class _DueCard extends ConsumerWidget {
  const _DueCard({required this.currency});

  final String currency;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final due = ref.watch(activityDueProvider);
    if (due == null) return const SizedBox.shrink();
    final card = ref.watch(paymentMethodInfoProvider).value;
    final details = [
      if (due.tripsToPay > 0) l.activityDueTrips(due.tripsToPay),
      if (card != null && card.isValid && card.cardLast4 != null)
        l.activityDueCard(card.cardLast4!),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.page),
      child: AppCard(
        padding: const EdgeInsets.all(Space.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.activityDueTitle, style: TextStyles.body.copyWith(color: Palette.text2)),
            const SizedBox(height: Space.s),
            Text(Fmt.money(due.amount, currency: currency), style: TextStyles.figure),
            if (details.isNotEmpty) ...[
              const SizedBox(height: Space.s),
              Text(details.join(' · '), style: TextStyles.secondary),
            ],
          ],
        ),
      ),
    );
  }
}
