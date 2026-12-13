import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/error/failure.dart';
import '../../core/format.dart';
import '../../data/contract/contract.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/city.dart';
import '../../state/offers.dart';
import '../../state/session.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/chips.dart';
import '../../ui/widgets/failure_view.dart';
import '../../ui/widgets/layout.dart';
import 'card_flow.dart';
import 'offer_widgets.dart';

/// Pre-authorisation the operator asks on the card before a ride, in cents
/// (contract feature, docs/api.md §5.7).
const _preAuthFeature = 'amount.cb.authorization.to.ask';

/// The offers tab (mockup "Offres · votre formule et les autres"): the
/// account's plans, its card, the offers on sale and past plans.
class OffersScreen extends ConsumerWidget {
  const OffersScreen({super.key, required this.contract});

  final String contract;

  Future<void> _refresh(WidgetRef ref) async {
    ref
      ..invalidate(offerCatalogProvider(contract))
      ..invalidate(accountSubscriptionsProvider)
      ..invalidate(paymentMethodInfoProvider)
      ..invalidate(accountBalanceProvider);
    try {
      await ref.read(offerSectionsViewProvider(contract).future);
    } catch (_) {
      // Shown by the list.
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    // Keeps the card registration alive while the hosted page is open.
    ref.watch(cardRegistrationProvider);
    final signedIn = ref.watch(accountKeyProvider) != null;
    final city = ref.watch(currentContractProvider);
    final brand = city?.displayName ?? contract;
    final currency = city?.currency ?? 'EUR';
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () => _refresh(ref),
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(child: ScreenHeader(title: l.offersTitle)),
              if (signedIn) ...[
                _PlansSliver(contract: contract, brand: brand),
                SliverToBoxAdapter(
                  child: _PaymentSection(city: city, currency: currency),
                ),
              ] else
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Space.page),
                    child: TintedBanner(
                      icon: LucideIcons.logIn,
                      title: l.offersSignInTitle,
                      subtitle: l.offersSignInToBuy(brand),
                      onTap: () => context.push('/login'),
                    ),
                  ),
                ),
              _OffersSliver(
                contract: contract,
                brand: brand,
                currency: currency,
                signedIn: signedIn,
              ),
              if (signedIn) _HistorySliver(contract: contract),
              const SliverToBoxAdapter(child: SizedBox(height: Space.xxxl)),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlansSliver extends ConsumerWidget {
  const _PlansSliver({required this.contract, required this.brand});

  final String contract;
  final String brand;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final plans = ref.watch(accountPlansProvider(contract));
    final current = plans.value?.current;
    if (current == null) {
      if (plans.hasError) {
        return SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.page),
            child: FailureBanner(
              failure: AppFailure.from(plans.error!, plans.stackTrace, 'subscriptions'),
              brand: brand,
              onRetry: () => ref.invalidate(accountSubscriptionsProvider),
            ),
          ),
        );
      }
      return const SliverToBoxAdapter(child: _Loading());
    }
    if (current.isEmpty) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.page),
          child: AppCard(
            padding: const EdgeInsets.all(Space.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.offersYourPlan.toUpperCase(), style: TextStyles.label),
                const SizedBox(height: Space.s),
                Text(l.offersNoPlan, style: TextStyles.rowTitle),
                const SizedBox(height: Space.xs),
                Text(l.offersNoPlanBody, style: TextStyles.secondary),
              ],
            ),
          ),
        ),
      );
    }
    return SliverList.separated(
      itemCount: current.length,
      separatorBuilder: (_, _) => const SizedBox(height: Space.m),
      itemBuilder: (_, i) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: Space.page),
        child: PlanCard(plan: current[i]),
      ),
    );
  }
}

/// The card, the pre-authorisation note and the balance.
class _PaymentSection extends ConsumerWidget {
  const _PaymentSection({required this.city, required this.currency});

  final Contract? city;
  final String currency;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final card = ref.watch(paymentMethodInfoProvider);
    final flow = ref.watch(cardRegistrationProvider);
    final balance = ref.watch(accountBalanceProvider).value;
    final preAuth = city?.featureInt(_preAuthFeature);
    final busy = flow.phase == CardPhase.opening || flow.phase == CardPhase.confirming;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.page, 0, Space.page, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionLabel(
            l.offersPaymentTitle.toUpperCase(),
            padding: const EdgeInsets.only(top: Space.xl, bottom: Space.s),
          ),
          if (card.hasError && card.value == null)
            FailureBanner(
              failure: AppFailure.from(card.error!, card.stackTrace, 'payment'),
              onRetry: () => ref.invalidate(paymentMethodInfoProvider),
            )
          else if (card.value == null && card.isLoading)
            const _Loading()
          else
            PaymentCard(
              info: card.value,
              busy: busy,
              onChange: () => startCardRegistration(context, ref, city),
            ),
          if (preAuth != null && preAuth > 0) ...[
            const SizedBox(height: Space.s),
            Text(
              l.offersPreAuth(Fmt.money(preAuth, currency: currency)),
              style: TextStyles.secondary,
            ),
          ],
          if (balance != null && balance.credit > 0) ...[
            const SizedBox(height: Space.s),
            Text(
              l.offersBalanceCredit(Fmt.money(balance.credit, currency: currency)),
              style: TextStyles.secondary,
            ),
          ],
        ],
      ),
    );
  }
}

class _OffersSliver extends ConsumerWidget {
  const _OffersSliver({
    required this.contract,
    required this.brand,
    required this.currency,
    required this.signedIn,
  });

  final String contract;
  final String brand;
  final String currency;
  final bool signedIn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final sections = ref.watch(offerSectionsViewProvider(contract));
    final value = sections.value;
    if (value == null) {
      if (sections.hasError) {
        return SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Space.page, Space.xl, Space.page, 0),
            child: FailureBanner(
              failure: AppFailure.from(sections.error!, sections.stackTrace, 'offers'),
              brand: brand,
              onRetry: () => ref.invalidate(offerCatalogProvider(contract)),
            ),
          ),
        );
      }
      return const SliverToBoxAdapter(child: _Loading());
    }
    if (value.isEmpty) {
      return SliverToBoxAdapter(
        child: EmptyState(
          icon: LucideIcons.ticket,
          title: l.offersEmpty,
          body: l.offersEmptyBody(brand),
        ),
      );
    }
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: SectionLabel((signedIn ? l.offersChange : l.offersOnSale).toUpperCase()),
        ),
        for (final section in value) ...[
          if (value.length > 1 || section.group != null)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(Space.page, Space.s, Space.page, Space.s),
                child: Text(section.group?.title ?? l.offersOther, style: TextStyles.bodyStrong),
              ),
            ),
          SliverList.separated(
            itemCount: section.entries.length,
            separatorBuilder: (_, _) => const SizedBox(height: Space.m),
            itemBuilder: (_, i) {
              final entry = section.entries[i];
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: Space.page),
                child: OfferCard(
                  entry: entry,
                  currency: currency,
                  onTap: () => context.push('/offers/offer/${entry.offer.id}'),
                ),
              );
            },
          ),
        ],
      ],
    );
  }
}

class _HistorySliver extends ConsumerWidget {
  const _HistorySliver({required this.contract});

  final String contract;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final past = ref.watch(accountPlansProvider(contract)).value?.past;
    if (past == null || past.isEmpty) return const SliverToBoxAdapter(child: SizedBox.shrink());
    return SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionLabel(l.offersHistory.toUpperCase()),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.page),
            child: InfoList(
              children: [
                for (final p in past)
                  InfoRow(
                    icon: LucideIcons.history,
                    title: planTitle(l, p),
                    subtitle: p.start != null && p.end != null
                        ? l.offersPeriod(apiDay(p.start!), apiDay(p.end!))
                        : null,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.all(Space.xxl),
    child: Center(
      child: SizedBox.square(dimension: 28, child: CircularProgressIndicator(strokeWidth: 2.5)),
    ),
  );
}
