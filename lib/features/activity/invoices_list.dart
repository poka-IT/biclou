import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/error/failure.dart';
import '../../core/format.dart';
import '../../data/account/models/common.dart';
import '../../data/account/models/offer.dart';
import '../../data/account/models/payment.dart';
import '../../domain/activity.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/activity.dart';
import '../../state/offers.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/chips.dart' show SectionLabel;
import '../../ui/widgets/failure_view.dart';
import '../../ui/widgets/layout.dart';
import 'document_share.dart';
import 'widgets.dart';

final _fileDate = DateFormat('yyyy-MM-dd');

/// Card charges with their PDF bill, and the receipts of paid periods.
class InvoicesSliver extends ConsumerWidget {
  const InvoicesSliver({
    super.key,
    required this.contract,
    required this.currency,
    required this.brand,
  });

  final String contract;
  final String currency;
  final String brand;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final txs = ref.watch(accountTransactionsProvider);
    final receipts = ref.watch(periodReceiptListProvider).value ?? const <ReceiptRef>[];
    final offers = ref.watch(offerCatalogProvider(contract)).value?.byId ?? const <int, Offer>{};
    final downloading = ref.watch(documentDownloadsProvider);
    final downloads = ref.read(documentDownloadsProvider.notifier);

    final list = txs.value;
    if (list == null) {
      return SliverToBoxAdapter(
        child: txs.hasError
            ? FailureView(
                failure: _failure(txs.error!),
                brand: brand,
                onRetry: () => ref.invalidate(accountTransactionsProvider),
              )
            : const LoadingBlock(),
      );
    }
    if (list.isEmpty && receipts.isEmpty) {
      return SliverToBoxAdapter(
        child: EmptyState(
          icon: LucideIcons.receipt,
          title: l.activityInvoicesEmpty,
          body: l.activityInvoicesEmptyBody,
        ),
      );
    }

    return SliverMainAxisGroup(
      slivers: [
        if (list.isNotEmpty) ...[
          SliverToBoxAdapter(child: SectionLabel(l.activityChargesTitle)),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.page),
              child: InfoList(
                children: [
                  for (final tx in list)
                    _InvoiceRow(
                      title: _title(l, tx, offers),
                      date: tx.createdAt,
                      amount: Fmt.money(tx.amount, currency: currency),
                      state: chargeStateOf(tx.status),
                      busy: downloading.contains(tx.id),
                      downloadLabel: l.activityBillDownload,
                      onTap: () => downloadAndShare(
                        context,
                        ref,
                        fetch: () => downloads.bill(tx.id),
                        filename: l.activityBillFile(
                          tx.createdAt == null ? tx.id : _fileDate.format(tx.createdAt!.toLocal()),
                        ),
                        brand: brand,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
        if (receipts.isNotEmpty) ...[
          SliverToBoxAdapter(child: SectionLabel(l.activityReceiptsTitle)),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.page),
              child: InfoList(
                children: [
                  for (final r in receipts)
                    _InvoiceRow(
                      title: l.activityReceiptRow,
                      date: r.date,
                      amount: Fmt.money(r.amount, currency: currency),
                      state: ChargeState.paid,
                      busy: downloading.contains(r.periodId),
                      downloadLabel: l.activityReceiptDownload,
                      onTap: () => downloadAndShare(
                        context,
                        ref,
                        fetch: () => downloads.receipt(r),
                        filename: l.activityReceiptFile(
                          r.date == null ? r.periodId : _fileDate.format(r.date!.toLocal()),
                        ),
                        brand: brand,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  static String _title(L10n l, Transaction tx, Map<int, Offer> offers) {
    final kind = switch (tx.nature) {
      TransactionNature.subscription => l.activityInvoicePurchase,
      TransactionNature.renewal => l.activityInvoiceRenewal,
      TransactionNature.consumption ||
      TransactionNature.consumptionReduction => l.activityInvoiceTrips,
      TransactionNature.unknown => l.activityInvoiceOther,
    };
    final offer = tx.offerId == null ? null : offers[tx.offerId]?.title;
    return offer == null ? kind : l.activityInvoiceOffer(kind, offer);
  }
}

class _InvoiceRow extends StatelessWidget {
  const _InvoiceRow({
    required this.title,
    required this.date,
    required this.amount,
    required this.state,
    required this.busy,
    required this.downloadLabel,
    required this.onTap,
  });

  final String title;
  final DateTime? date;
  final String amount;
  final ChargeState state;
  final bool busy;
  final String downloadLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      hint: downloadLabel,
      child: InkWell(
        onTap: busy ? null : onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.l, vertical: Space.m),
          child: Row(
            children: [
              IconTile(
                icon: busy ? LucideIcons.hourglass : LucideIcons.fileDown,
                color: Palette.text2,
              ),
              const SizedBox(width: Space.l),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: TextStyles.bodyStrong),
                    if (date != null) Text(Fmt.day(date!), style: TextStyles.secondary),
                  ],
                ),
              ),
              const SizedBox(width: Space.m),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(amount, style: TextStyles.bodyStrong.merge(TextStyles.tabular)),
                  const SizedBox(height: Space.xs),
                  ChargeChip(state),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

AppFailure _failure(Object e) => AppFailure.from(e, null, 'transactions');
