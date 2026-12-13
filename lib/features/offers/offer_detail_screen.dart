import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/error/failure.dart';
import '../../core/format.dart';
import '../../data/account/models/offer.dart';
import '../../data/contract/contract.dart';
import '../../domain/offers.dart';
import '../../domain/purchase.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/activity.dart';
import '../../state/city.dart';
import '../../state/offers.dart';
import '../../state/session.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/chips.dart';
import '../../ui/widgets/failure_view.dart';
import '../../ui/widgets/layout.dart';
import '../../ui/widgets/sign_in_required.dart';
import '../activity/document_share.dart';
import 'card_flow.dart';
import 'offer_widgets.dart';

/// One offer: price, description, conditions, and its purchase when Biclou
/// sells it (docs/api.md §6.5).
class OfferDetailScreen extends ConsumerWidget {
  const OfferDetailScreen({super.key, required this.contract, required this.offerId});

  final String contract;
  final int offerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final city = ref.watch(currentContractProvider);
    final brand = city?.displayName ?? contract;
    final currency = city?.currency ?? 'EUR';
    final signedIn = ref.watch(accountKeyProvider) != null;
    final catalog = ref.watch(offerCatalogProvider(contract));
    final offer = catalog.value?.byId[offerId];
    final entry = _entryOf(ref.watch(offerSectionsViewProvider(contract)).value, offer);

    final back = ScreenHeader(
      title: offer?.title ?? l.offersTitle,
      leadingIcon: LucideIcons.arrowLeft,
      leadingTooltip: MaterialLocalizations.of(context).backButtonTooltip,
      onLeading: () => context.pop(),
    );

    final Widget body;
    if (offer == null || entry == null) {
      body = switch (catalog) {
        AsyncValue(:final error?, :final stackTrace) when catalog.value == null => FailureView(
          failure: AppFailure.from(error, stackTrace, 'offers'),
          brand: brand,
          onRetry: () => ref.invalidate(offerCatalogProvider(contract)),
        ),
        AsyncValue(hasValue: true) => EmptyState(icon: LucideIcons.ticket, title: l.offersNotFound),
        _ => const Center(child: CircularProgressIndicator()),
      };
    } else {
      body = ListView(
        padding: const EdgeInsets.fromLTRB(Space.page, 0, Space.page, Space.xxxl),
        children: [
          Text(offerPrice(l, offer, currency), style: TextStyles.figure),
          if (entry.owned) ...[
            const SizedBox(height: Space.s),
            Align(
              alignment: Alignment.centerLeft,
              child: StateChip(l.offersYourOffer, tone: ChipTone.brick),
            ),
          ],
          if (plainText(offer.description ?? offer.shortDescription) case final text?) ...[
            const SizedBox(height: Space.l),
            Text(text, style: TextStyles.body),
          ],
          _Conditions(offer: offer),
          const SizedBox(height: Space.xl),
          _BuyArea(
            entry: entry,
            city: city,
            contract: contract,
            brand: brand,
            currency: currency,
            signedIn: signedIn,
          ),
        ],
      );
    }
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            back,
            Expanded(child: body),
          ],
        ),
      ),
    );
  }

  static OfferEntry? _entryOf(List<OfferSection>? sections, Offer? offer) {
    if (offer == null) return null;
    for (final s in sections ?? const <OfferSection>[]) {
      for (final e in s.entries) {
        if (e.offer.id == offer.id) return e;
      }
    }
    return OfferEntry(offer: offer);
  }
}

class _Conditions extends StatelessWidget {
  const _Conditions({required this.offer});

  final Offer offer;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final duration = offer.duration;
    final durationText = duration == null || duration <= 0
        ? null
        : switch (offer.paymentFrequency) {
            PaymentFrequency.monthly => l.offersDurationMonths(duration),
            PaymentFrequency.immediate => l.offersDurationDays(duration),
            PaymentFrequency.unknown => null,
          };
    final rows = <Widget>[
      if (durationText != null) InfoRow(icon: LucideIcons.calendar, title: durationText),
      if (maxTickets(offer) > 1)
        InfoRow(icon: LucideIcons.ticket, title: l.offersTicketsMax(maxTickets(offer))),
      if (_age(l, offer) case final age?) InfoRow(icon: LucideIcons.idCard, title: age),
      if (offer.renewal case final r? when r.isAuto)
        InfoRow(icon: LucideIcons.repeat, title: l.offersRenewalAuto),
      if (offer.proofs.where((p) => p.name?.trim().isNotEmpty ?? false).toList() case final proofs
          when proofs.isNotEmpty)
        InfoRow(
          icon: LucideIcons.fileText,
          title: l.offersProofs,
          subtitle: proofs.map((p) => p.name!.trim()).join(', '),
        ),
      if (offer.validityEnd case final end?)
        InfoRow(icon: LucideIcons.hourglass, title: l.offersOnSaleUntil(apiDay(end))),
    ];
    if (rows.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(
          l.offersConditions.toUpperCase(),
          padding: const EdgeInsets.only(top: Space.xl, bottom: Space.s),
        ),
        InfoList(children: rows),
      ],
    );
  }

  static String? _age(L10n l, Offer o) => switch ((o.ageMin, o.ageMax)) {
    (final min?, final max?) => l.offersAgeRange(min, max),
    (final min?, null) => l.offersAgeMin(min),
    (null, final max?) => l.offersAgeMax(max),
    _ => null,
  };
}

/// Whatever stands between the user and the purchase, or the purchase.
class _BuyArea extends StatelessWidget {
  const _BuyArea({
    required this.entry,
    required this.city,
    required this.contract,
    required this.brand,
    required this.currency,
    required this.signedIn,
  });

  final OfferEntry entry;
  final Contract? city;
  final String contract;
  final String brand;
  final String currency;
  final bool signedIn;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return switch (buyBlock(entry, signedIn: signedIn)) {
      BuyBlock.notInApp => _NotInApp(city: city, brand: brand),
      BuyBlock.signedOut => SignInRequired(brand: brand, body: l.offersSignInToBuy(brand)),
      BuyBlock.ineligible => TintedBanner(
        icon: LucideIcons.circleAlert,
        color: Palette.warning,
        title: l.offersIneligibleTitle,
        subtitle: eligibilityText(l, entry.eligibility!),
      ),
      BuyBlock.unavailable => TintedBanner(
        icon: LucideIcons.circleAlert,
        color: Palette.warning,
        title: l.offersUnavailable,
        subtitle: l.offersUnavailableBody(brand),
      ),
      BuyBlock.none => PurchasePanel(
        offer: entry.offer,
        city: city,
        contract: contract,
        brand: brand,
        currency: currency,
      ),
    };
  }
}

class _NotInApp extends StatelessWidget {
  const _NotInApp({required this.city, required this.brand});

  final Contract? city;
  final String brand;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final site = Uri.tryParse(city?.url ?? '');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TintedBanner(
          icon: LucideIcons.info,
          color: Palette.docks,
          title: l.offersNotInApp,
          subtitle: l.offersNotInAppBody(brand),
        ),
        if (site != null && site.hasScheme) ...[
          const SizedBox(height: Space.l),
          OutlinedButton.icon(
            onPressed: () => unawaited(launchUrl(site, mode: LaunchMode.externalApplication)),
            icon: const Icon(LucideIcons.externalLink, size: 18),
            label: Text(l.offersOpenSite(brand)),
          ),
        ],
      ],
    );
  }
}

/// The purchase of a ticket: quote, card, terms, payment, and the
/// read-back of an uncertain answer (docs/api.md §4.4, §6.5).
class PurchasePanel extends ConsumerStatefulWidget {
  const PurchasePanel({
    super.key,
    required this.offer,
    required this.city,
    required this.contract,
    required this.brand,
    required this.currency,
  });

  final Offer offer;
  final Contract? city;
  final String contract;
  final String brand;
  final String currency;

  @override
  ConsumerState<PurchasePanel> createState() => _PurchasePanelState();
}

class _PurchasePanelState extends ConsumerState<PurchasePanel> {
  var _tickets = 1;
  var _termsAccepted = false;

  PurchaseFlowProvider get _provider => purchaseFlowProvider(widget.offer.id);

  @override
  void initState() {
    super.initState();
    // A quote charges nothing (docs/api.md §6.5): asked as soon as the
    // panel shows.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && ref.read(_provider) is PurchaseIdle) _quote();
    });
  }

  void _quote() => unawaited(ref.read(_provider.notifier).quote(widget.offer, _tickets));

  void _setTickets(int n) {
    setState(() => _tickets = n);
    _quote();
  }

  Future<void> _readTerms() => downloadAndShare(
    context,
    ref,
    fetch: () => ref.read(documentDownloadsProvider.notifier).terms(widget.contract),
    filename: L10n.of(context).payTermsFile,
    brand: widget.brand,
  );

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final state = ref.watch(_provider);
    return switch (state) {
      PurchaseSucceeded() => _Outcome(
        icon: LucideIcons.circleCheck,
        color: Palette.success,
        title: l.paySucceededTitle,
        body: l.paySucceededBody,
        action: FilledButton(onPressed: () => context.go('/offers'), child: Text(l.payBack)),
      ),
      PurchaseVerifying(:final pending) => _Outcome(
        icon: LucideIcons.hourglass,
        color: Palette.warning,
        title: l.payVerifyingTitle,
        body: pending.offerId == widget.offer.id ? l.payVerifyingBody : l.payPendingOther,
        busy: true,
      ),
      PurchaseUnsettled(:final pending, :final failure) => _Outcome(
        icon: LucideIcons.hourglass,
        color: Palette.warning,
        title: l.payUnsettledTitle,
        body: pending.offerId == widget.offer.id ? l.payUnsettledBody : l.payPendingOther,
        failure: failure,
        brand: widget.brand,
        action: OutlinedButton.icon(
          onPressed: () => unawaited(ref.read(_provider.notifier).check()),
          icon: const Icon(LucideIcons.refreshCw, size: 18),
          label: Text(l.payCheckAgain),
        ),
      ),
      PurchaseSending() => _Outcome(
        icon: LucideIcons.creditCard,
        color: Palette.brick,
        title: l.paySending,
        body: l.paySendingBody,
        busy: true,
      ),
      _ => _form(context, l, state),
    };
  }

  Widget _form(BuildContext context, L10n l, PurchaseState state) {
    final card = ref.watch(paymentMethodInfoProvider).value;
    final cardFlow = ref.watch(cardRegistrationProvider);
    final cardBusy = cardFlow.phase == CardPhase.opening || cardFlow.phase == CardPhase.confirming;
    final cardValid = card?.isValid ?? false;
    final max = maxTickets(widget.offer);
    final quoted = state is PurchaseQuoted ? state : null;
    final canPay = quoted != null && cardValid && _termsAccepted;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (state case PurchaseRefused(:final failure)) ...[
          FailureBanner(failure: failure, brand: widget.brand),
          const SizedBox(height: Space.l),
        ],
        if (state is PurchaseRefuted) ...[
          TintedBanner(
            icon: LucideIcons.circleX,
            color: Palette.danger,
            title: l.payRefutedTitle,
            subtitle: l.payRefutedBody,
          ),
          const SizedBox(height: Space.l),
        ],
        AppCard(
          padding: const EdgeInsets.all(Space.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (max > 1) ...[
                _TicketStepper(
                  value: _tickets,
                  max: max,
                  enabled: state is! PurchaseQuoting,
                  onChanged: _setTickets,
                ),
                const Divider(height: Space.xxl, color: Palette.field),
              ],
              switch (state) {
                PurchaseQuoted(:final quote, :final total) => _QuoteView(
                  quote: quote,
                  total: total,
                  currency: widget.currency,
                ),
                PurchaseQuoteFailed(:final failure) => FailureBanner(
                  failure: failure,
                  brand: widget.brand,
                  onRetry: _quote,
                ),
                PurchaseQuoting() => const Padding(
                  padding: EdgeInsets.all(Space.l),
                  child: Center(
                    child: SizedBox.square(
                      dimension: 24,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                ),
                _ => Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: _quote,
                    icon: const Icon(LucideIcons.refreshCw, size: 18),
                    label: Text(l.payQuote),
                  ),
                ),
              },
            ],
          ),
        ),
        const SizedBox(height: Space.l),
        if (cardValid)
          Row(
            children: [
              const Icon(LucideIcons.creditCard, size: 18, color: Palette.text2),
              const SizedBox(width: Space.s),
              Expanded(
                child: Text(
                  card!.cardLast4 == null ? l.offersCardLabel : l.payWithCard(card.cardLast4!),
                  style: TextStyles.secondary,
                ),
              ),
            ],
          )
        else
          TintedBanner(
            icon: LucideIcons.creditCard,
            color: Palette.warning,
            title: l.payNeedsCard,
            subtitle: l.payNeedsCardBody,
            trailing: cardBusy
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(LucideIcons.chevronRight, size: 18, color: Palette.muted),
            onTap: cardBusy ? null : () => startCardRegistration(context, ref, widget.city),
          ),
        const SizedBox(height: Space.m),
        _TermsRow(
          accepted: _termsAccepted,
          onChanged: (v) => setState(() => _termsAccepted = v),
          onRead: _readTerms,
        ),
        const SizedBox(height: Space.l),
        FilledButton(
          onPressed: canPay
              ? () => unawaited(
                  ref.read(_provider.notifier).pay(widget.offer, browserInfoOf(context)),
                )
              : null,
          child: Text(
            quoted == null
                ? l.payConfirmNoPrice
                : l.payConfirm(Fmt.money(quoted.total, currency: widget.currency)),
          ),
        ),
      ],
    );
  }
}

class _QuoteView extends StatelessWidget {
  const _QuoteView({required this.quote, required this.total, required this.currency});

  final Quote quote;
  final int total;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final end = quote.subscriptionEndDate;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(l.payTotal, style: TextStyles.body)),
            Text(Fmt.money(total, currency: currency), style: TextStyles.figureSmall),
          ],
        ),
        if (quote.reductionAmount > 0) ...[
          const SizedBox(height: Space.xs),
          Text(
            l.payReduction(Fmt.money(quote.reductionAmount, currency: currency)),
            style: TextStyles.secondary,
          ),
        ],
        if (end != null) ...[
          const SizedBox(height: Space.xs),
          Text(l.payEndDate(Fmt.when(end)), style: TextStyles.secondary),
        ],
      ],
    );
  }
}

class _TicketStepper extends StatelessWidget {
  const _TicketStepper({
    required this.value,
    required this.max,
    required this.enabled,
    required this.onChanged,
  });

  final int value;
  final int max;
  final bool enabled;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return Row(
      children: [
        Expanded(child: Text(l.payTickets, style: TextStyles.body)),
        IconButton(
          tooltip: l.payTicketsLess,
          onPressed: enabled && value > 1 ? () => onChanged(value - 1) : null,
          icon: const Icon(LucideIcons.minus),
        ),
        SizedBox(
          width: Space.xxxl,
          child: Text('$value', textAlign: TextAlign.center, style: TextStyles.figureSmall),
        ),
        IconButton(
          tooltip: l.payTicketsMore,
          onPressed: enabled && value < max ? () => onChanged(value + 1) : null,
          icon: const Icon(LucideIcons.plus),
        ),
      ],
    );
  }
}

class _TermsRow extends StatelessWidget {
  const _TermsRow({required this.accepted, required this.onChanged, required this.onRead});

  final bool accepted;
  final ValueChanged<bool> onChanged;
  final VoidCallback onRead;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return Row(
      children: [
        Expanded(
          child: Semantics(
            checked: accepted,
            child: InkWell(
              onTap: () => onChanged(!accepted),
              borderRadius: BorderRadius.circular(Radii.tile),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: Space.touch),
                child: Row(
                  children: [
                    Checkbox(value: accepted, onChanged: (v) => onChanged(v ?? false)),
                    Expanded(child: Text(l.payTerms, style: TextStyles.body)),
                  ],
                ),
              ),
            ),
          ),
        ),
        TextButton(onPressed: onRead, child: Text(l.payReadTerms)),
      ],
    );
  }
}

/// A full-width outcome card: sending, verifying, done.
class _Outcome extends StatelessWidget {
  const _Outcome({
    required this.icon,
    required this.color,
    required this.title,
    required this.body,
    this.busy = false,
    this.failure,
    this.brand,
    this.action,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String body;
  final bool busy;
  final AppFailure? failure;
  final String? brand;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(Space.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (busy)
                const SizedBox.square(
                  dimension: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                )
              else
                Icon(icon, color: color, size: 22),
              const SizedBox(width: Space.m),
              Expanded(child: Text(title, style: TextStyles.rowTitle)),
            ],
          ),
          const SizedBox(height: Space.s),
          Text(body, style: TextStyles.body.copyWith(color: Palette.text2)),
          if (failure != null) ...[
            const SizedBox(height: Space.l),
            FailureBanner(failure: failure!, brand: brand),
          ],
          if (action != null) ...[const SizedBox(height: Space.l), action!],
        ],
      ),
    );
  }
}
