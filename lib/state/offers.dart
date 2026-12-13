import 'dart:async';
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../core/error/failure.dart';
import '../core/log/log.dart';
import '../core/pref_keys.dart';
import '../data/account/models/cgau.dart';
import '../data/account/models/common.dart';
import '../data/account/models/offer.dart';
import '../data/account/models/payment.dart';
import '../data/account/models/process.dart';
import '../data/account/models/subscription.dart';
import '../data/api/api_client.dart';
import '../domain/offers.dart';
import '../domain/purchase.dart';
import 'account.dart';
import 'environment.dart';
import 'ride.dart';
import 'services.dart';
import 'session.dart';

part 'offers.g.dart';

// State of the offers tab and of the payment flows. The rules (plans,
// sections, purchase steps, settling) are pure functions of
// lib/domain/offers.dart and lib/domain/purchase.dart; this file wires
// them to the API.

/// The registered payment method; null when signed out.
@riverpod
Future<PaymentMethodInfo?> paymentMethodInfo(Ref ref) async =>
    ref.watch(accountApiProvider)?.paymentMethod();

/// What the account owes or holds, cents; null when signed out.
@riverpod
Future<Balance?> accountBalance(Ref ref) async => ref.watch(accountApiProvider)?.balance();

/// Past, current and future subscriptions; empty when signed out.
@riverpod
Future<List<Subscription>> accountSubscriptions(Ref ref) async {
  final api = ref.watch(accountApiProvider);
  if (api == null) return const [];
  return api.subscriptions(periods: PeriodFilter.values.toSet());
}

/// The offers and offer groups of a contract. Needs only the client token.
final class OfferCatalog {
  OfferCatalog({required this.groups, required this.offers})
    : byId = {for (final o in offers) o.id: o};

  final List<OfferGroup> groups;
  final List<Offer> offers;
  final Map<int, Offer> byId;
}

@riverpod
Future<OfferCatalog> offerCatalog(Ref ref, String contract) async {
  final api = ref.watch(contractContentApiProvider(contract));
  final both = await Future.wait<Object>([api.offerGroups(), api.offers()]);
  final groups = both[0] as List<OfferGroup>;
  final offers = both[1] as List<Offer>;
  log.i('offers', 'catalogue loaded', {'groups': groups.length, 'offers': offers.length});
  return OfferCatalog(groups: groups, offers: offers);
}

/// The user's plans, current and past; null when signed out. The offer
/// titles come from the catalogue when it loads.
@riverpod
Future<({List<PlanView> current, List<PlanView> past})?> accountPlans(
  Ref ref,
  String contract,
) async {
  if (ref.watch(accountKeyProvider) == null) return null;
  final offers = ref.watch(offerCatalogProvider(contract)).value?.byId ?? const <int, Offer>{};
  final subs = await ref.watch(accountSubscriptionsProvider.future);
  final now = clock.now();
  return (current: currentPlans(subs, offers, now), past: pastPlans(subs, offers, now));
}

/// The offers on sale by section. Signed in, each offer also says whether
/// the account has it, may buy it, and is eligible; those reads are extras
/// and their failure only drops the information.
@riverpod
Future<List<OfferSection>> offerSectionsView(Ref ref, String contract) async {
  final api = ref.watch(accountApiProvider);
  final subsFuture = api == null ? null : ref.watch(accountSubscriptionsProvider.future);
  final catalog = await ref.watch(offerCatalogProvider(contract).future);
  if (api == null || subsFuture == null) {
    return offerSections(groups: catalog.groups, offers: catalog.offers, now: clock.now());
  }

  Future<T?> optional<T>(Future<T> f, String what) async {
    try {
      return await f;
    } catch (e, st) {
      log.failure(
        'offers',
        AppFailure.from(e, st, what),
        '$what unavailable, offers shown without it',
      );
      return null;
    }
  }

  final groupsToCheck = [
    for (final g in catalog.groups)
      if (g.offerIds.any((id) => catalog.byId[id]?.isOnMobile ?? false)) g.id,
  ];
  final (available, eligibilityLists, subs) = await (
    optional(api.availableOfferIds(), 'offers.available'),
    Future.wait([
      for (final id in groupsToCheck) optional(api.offerGroupEligibility(id), 'offers.eligibility'),
    ]),
    optional(subsFuture, 'subscriptions'),
  ).wait;
  final now = clock.now();
  final owned = {
    for (final p in currentPlans(subs ?? const [], catalog.byId, now))
      if (p.period?.offerId != null) p.period!.offerId!,
  };
  return offerSections(
    groups: catalog.groups,
    offers: catalog.offers,
    now: now,
    availableIds: available?.toSet(),
    eligibility: {
      for (final list in eligibilityLists)
        for (final e in list ?? const <OfferEligibility>[]) e.offerId: e,
    },
    ownedOfferIds: owned,
  );
}

/// The terms in force, whose version a purchase sends.
@riverpod
Future<Cgau> validTerms(Ref ref, String contract) =>
    ref.watch(contractContentApiProvider(contract)).validCgau();

// ---------------------------------------------------------------------------
// Purchase

PendingPurchase? _readPending(Ref ref, String accountId) {
  final raw = ref.read(preferencesProvider).getString(PrefKeys.pendingPurchase);
  if (raw == null) return null;
  try {
    final p = PendingPurchase.fromJson(jsonDecode(raw));
    return p?.accountId == accountId ? p : null;
  } on FormatException {
    return null;
  }
}

/// The purchase of a ticket of [offerId] (docs/api.md §6.5), through the
/// steps of [reducePurchase]. A purchase is sent once, on the user's
/// confirmation; an uncertain one is saved before sending and settled by
/// reading `transactions` and `subscriptions` back, never by sending again
/// (§4.4). While one is unsettled, no other purchase of the account starts.
@riverpod
class PurchaseFlow extends _$PurchaseFlow {
  Timer? _recheck;

  @override
  PurchaseState build(int offerId) {
    ref.onDispose(() => _recheck?.cancel());
    final key = ref.watch(accountKeyProvider);
    if (key == null) return const PurchaseIdle();
    final pending = _readPending(ref, key.accountId);
    if (pending == null) return const PurchaseIdle();
    log.i('pay', 'unsettled purchase found', {'offer': pending.offerId});
    Future.microtask(check);
    return PurchaseVerifying(pending);
  }

  void _dispatch(PurchaseEvent e) => state = reducePurchase(state, e);

  /// Asks the price of [tickets] tickets. Charges nothing (§6.5).
  Future<void> quote(Offer offer, int tickets) async {
    final api = ref.read(accountApiProvider);
    final badge = purchaseBadge(offer);
    if (api == null || badge == null) return;
    _dispatch(QuoteAsked(tickets));
    if (state is! PurchaseQuoting) return;
    try {
      // birthDate and paymentMethod only for a complete account with a
      // valid card, as the official app sends them (§6.5).
      final cardValid = ref.read(paymentMethodInfoProvider).value?.isValid ?? false;
      final birth = cardValid ? (await api.account()).birthDate : null;
      final result = await api.quote(
        offerId: offer.id,
        badgeId: badge.id,
        request: QuoteRequest(
          subscriptionStart: clock.now(),
          birthDate: birth,
          paymentMethod: cardValid ? PaymentMethod.cb : null,
        ),
      );
      final quote = result.valueOrThrow;
      log.i('pay', 'quote', {'offer': offer.id, 'tickets': tickets, 'final': quote.finalPrice});
      if (ref.mounted) _dispatch(QuoteAnswered(quote));
    } catch (e, st) {
      final f = AppFailure.from(e, st, 'quote');
      log.failure('pay', f, 'quote failed');
      if (ref.mounted) _dispatch(QuoteFailed(f));
    }
  }

  /// Buys the quoted tickets with the registered card. Does nothing unless
  /// the state is [PurchaseQuoted]: a second tap cannot send twice.
  Future<void> pay(Offer offer, BrowserInfo browser) async {
    final api = ref.read(accountApiProvider);
    final quoted = state;
    final badge = purchaseBadge(offer);
    if (api == null || badge == null || quoted is! PurchaseQuoted) return;
    _dispatch(const PayAsked());
    final prefs = ref.read(preferencesProvider);
    final content = ref.read(contractContentApiProvider(api.contract));

    final PendingPurchase pending;
    final String terms;
    try {
      final reads = await Future.wait<Object>([
        content.validCgau(),
        api.transactions(),
        api.subscriptions(periods: PeriodFilter.values.toSet()),
      ]);
      terms = (reads[0] as Cgau).version;
      pending = PendingPurchase.snapshot(
        accountId: api.accountId,
        offerId: offer.id,
        sentAt: clock.now(),
        transactions: reads[1] as List<Transaction>,
        subscriptions: reads[2] as List<Subscription>,
      );
      // Saved before sending: an app killed mid-request settles it at the
      // next start.
      await prefs.setString(PrefKeys.pendingPurchase, jsonEncode(pending.toJson()));
    } catch (e, st) {
      final f = AppFailure.from(e, st, 'purchase.prepare');
      log.failure('pay', f, 'purchase not sent: a prerequisite failed');
      if (ref.mounted) _dispatch(NotSent(f));
      return;
    }

    final request = ProcessRequest.shortTermSubscription(
      offerId: offer.id,
      badgeId: badge.id,
      badgeType: badge.type.api,
      browser: browser,
      cgauVersion: terms,
      startDate: clock.now(),
      nbTickets: quoted.tickets > 1 ? quoted.tickets : null,
    );
    log.i('pay', 'purchase sent', {'offer': offer.id, 'tickets': quoted.tickets});
    final outcome = classifyProcess(await api.runProcess(request), 'purchase');
    log.i('pay', 'purchase answered', {'offer': offer.id, 'outcome': _name(outcome)});
    if (outcome is! ProcessUncertain) await prefs.remove(PrefKeys.pendingPurchase);
    if (outcome is ProcessRefused) log.failure('pay', outcome.failure, 'purchase refused');
    if (!ref.mounted) return;
    _dispatch(PurchaseSent(outcome, pending));
    if (outcome is ProcessSucceeded) _refreshAccount();
    if (state is PurchaseVerifying) await check();
  }

  /// Reads back to settle an uncertain purchase.
  Future<void> check() async {
    if (state is PurchaseUnsettled) _dispatch(const CheckAsked());
    final s = state;
    final api = ref.read(accountApiProvider);
    if (s is! PurchaseVerifying || api == null) return;
    final prefs = ref.read(preferencesProvider);
    try {
      final reads = await Future.wait<Object>([
        api.transactions(),
        api.subscriptions(periods: const {PeriodFilter.current, PeriodFilter.future}),
      ]);
      final settlement = settlePurchase(
        s.pending,
        transactions: reads[0] as List<Transaction>,
        subscriptions: reads[1] as List<Subscription>,
        now: clock.now(),
      );
      log.i('pay', 'purchase checked', {'offer': s.pending.offerId, 'settlement': settlement.name});
      if (settlement != Settlement.unknown) await prefs.remove(PrefKeys.pendingPurchase);
      if (!ref.mounted) return;
      _dispatch(PurchaseChecked(settlement));
      if (settlement == Settlement.confirmed) _refreshAccount();
      if (state is PurchaseUnsettled) _scheduleRecheck(s.pending);
    } catch (e, st) {
      final f = AppFailure.from(e, st, 'purchase.check');
      log.failure('pay', f, 'purchase check failed');
      if (ref.mounted) _dispatch(CheckFailed(f));
    }
  }

  /// One automatic read-back when the settle window closes: reads only.
  void _scheduleRecheck(PendingPurchase p) {
    _recheck?.cancel();
    final due = p.sentAt.add(settleWindow + const Duration(seconds: 5)).difference(clock.now());
    if (due.isNegative) return;
    _recheck = Timer(due, () {
      if (ref.mounted) unawaited(check());
    });
  }

  void _refreshAccount() {
    ref
      ..invalidate(accountSubscriptionsProvider)
      // The new ticket can release a bike at once (a friend's, §6.7).
      ..invalidate(rideSubscriptionsProvider)
      ..invalidate(accountBalanceProvider)
      ..invalidate(paymentMethodInfoProvider);
  }
}

String _name(ProcessOutcome o) => switch (o) {
  ProcessSucceeded() => 'succeeded',
  ProcessRefused() => 'refused',
  ProcessUncertain() => 'uncertain',
};

// ---------------------------------------------------------------------------
// Card registration

enum CardPhase { idle, opening, confirming, finished }

/// Where the card registration stands.
final class CardFlowState {
  const CardFlowState(this.phase, {this.result, this.failure});

  final CardPhase phase;
  final CardResult? result;
  final AppFailure? failure;
}

/// Registers or changes the card through the Worldline hosted page
/// (docs/api.md §6.5): open a checkout, let the user type the card in the
/// page, then confirm with `REGISTER_PAYMENT_METHOD`. Nothing is charged.
@riverpod
class CardRegistration extends _$CardRegistration {
  @override
  CardFlowState build() {
    ref.watch(accountKeyProvider);
    return const CardFlowState(CardPhase.idle);
  }

  /// Opens a hosted page that comes back to [returnUrl]. Null on failure
  /// (shown in the state). No money moves: the user may simply retry.
  Future<CheckoutSession?> open(String returnUrl) async {
    final api = ref.read(accountApiProvider);
    if (api == null || state.phase == CardPhase.opening || state.phase == CardPhase.confirming) {
      return null;
    }
    state = const CardFlowState(CardPhase.opening);
    final result = await api.openCheckout(CheckoutRequest(returnUrl: returnUrl));
    if (!ref.mounted) return null;
    switch (result) {
      case WriteOk(:final value):
        log.i('pay', 'checkout opened');
        state = const CardFlowState(CardPhase.idle);
        return value;
      case WriteFailed(:final failure):
        log.failure('pay', failure, 'checkout not opened');
        state = CardFlowState(CardPhase.finished, failure: failure);
        return null;
    }
  }

  /// Confirms the card typed in [session]'s page. An uncertain answer is
  /// settled by reading the payment method back (§4.4).
  Future<CardResult> confirm(CheckoutSession session, BrowserInfo browser) async {
    final api = ref.read(accountApiProvider);
    if (api == null || state.phase == CardPhase.confirming) return CardResult.uncertain;
    state = const CardFlowState(CardPhase.confirming);
    // Only used to recognise a change after an uncertain answer.
    final before = ref.read(paymentMethodInfoProvider).value;
    final outcome = classifyProcess(
      await api.runProcess(
        ProcessRequest.registerPaymentMethod(checkoutId: session.id, browser: browser),
      ),
      'card',
    );
    var result = cardResult(outcome);
    AppFailure? failure = switch (outcome) {
      ProcessRefused(:final failure) || ProcessUncertain(:final failure) => failure,
      ProcessSucceeded() => null,
    };
    if (result == CardResult.uncertain) {
      try {
        final after = await api.paymentMethod();
        if (cardChanged(before, after)) {
          result = CardResult.registered;
          failure = null;
        }
      } catch (e, st) {
        log.failure('pay', AppFailure.from(e, st, 'payment'), 'card check failed');
      }
    }
    log.i('pay', 'card registration', {'result': result.name});
    if (failure != null && result != CardResult.cancelled) {
      log.failure('pay', failure, 'card registration failed');
    }
    if (!ref.mounted) return result;
    ref.invalidate(paymentMethodInfoProvider);
    state = CardFlowState(CardPhase.finished, result: result, failure: failure);
    return result;
  }

  /// The user closed the hosted page before it came back.
  void abandon() {
    log.i('pay', 'checkout closed by the user');
    state = const CardFlowState(CardPhase.idle);
  }

  void reset() => state = const CardFlowState(CardPhase.idle);
}
