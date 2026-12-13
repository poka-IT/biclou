/// Buying a ticket and registering a card: the outcome of a process, the
/// settling of an uncertain purchase by reading back, and the purchase
/// step machine (docs/api.md §4.4, §6.5).
library;

import '../core/error/error_codes.dart';
import '../core/error/failure.dart';
import '../core/json.dart';
import '../data/account/models/offer.dart';
import '../data/account/models/payment.dart';
import '../data/account/models/process.dart';
import '../data/account/models/subscription.dart';
import '../data/api/api_client.dart';
import 'offers.dart';

// ---------------------------------------------------------------------------
// Process outcome

/// What a `POST .../processes` did, all cases folded: HTTP failure, `200`
/// with `inError`, `toResume`.
sealed class ProcessOutcome {
  const ProcessOutcome();
}

final class ProcessSucceeded extends ProcessOutcome {
  const ProcessSucceeded(this.result);
  final ProcessResult result;
}

/// Certainly not applied.
final class ProcessRefused extends ProcessOutcome {
  const ProcessRefused(this.failure);
  final AppFailure failure;
}

/// May have been applied: settle by reading back, never by sending again.
final class ProcessUncertain extends ProcessOutcome {
  const ProcessUncertain(this.failure);
  final AppFailure failure;
}

ProcessOutcome classifyProcess(WriteResult<ProcessResult> r, String operation) => switch (r) {
  WriteOk(:final value) when value.inError => ProcessRefused(value.failure(operation)!),
  // A 3-D Secure step is awaited; Biclou does not resume processes
  // (`PATCH .../processes/{id}`, docs/api.md §5.11), so the purchase may or
  // may not complete.
  WriteOk(:final value) when value.toResume => ProcessUncertain(
    AppFailure(FailureKind.uncertain, code: 'process.toResume', status: 200, operation: operation),
  ),
  WriteOk(:final value) => ProcessSucceeded(value),
  WriteFailed(:final failure, certain: true) => ProcessRefused(failure),
  WriteFailed(:final failure) => ProcessUncertain(failure),
};

// ---------------------------------------------------------------------------
// Settling an uncertain purchase

/// How long a purchase may take to show in `transactions` and
/// `subscriptions` before its absence counts as a refusal. DC measured the
/// process at about 3 s (docs/api.md §6.5); two minutes is the read-back
/// window the doc gives for the other writes (§4.4).
const settleWindow = Duration(minutes: 2);

/// A purchase sent whose outcome is not known yet, kept per account until
/// a read-back settles it (docs/api.md §4.4). Saved before sending, so that
/// an app killed mid-request still settles it at the next start.
final class PendingPurchase {
  const PendingPurchase({
    required this.accountId,
    required this.offerId,
    required this.sentAt,
    required this.knownTransactionIds,
    required this.knownPeriodIds,
  });

  /// The charges and periods present before sending: anything else that
  /// matches the offer is the purchase.
  factory PendingPurchase.snapshot({
    required String accountId,
    required int offerId,
    required DateTime sentAt,
    required Iterable<Transaction> transactions,
    required Iterable<Subscription> subscriptions,
  }) => PendingPurchase(
    accountId: accountId,
    offerId: offerId,
    sentAt: sentAt,
    knownTransactionIds: {for (final t in transactions) t.id},
    knownPeriodIds: {
      for (final s in subscriptions)
        for (final p in s.periods) p.id,
    },
  );

  final String accountId;
  final int offerId;
  final DateTime sentAt;
  final Set<String> knownTransactionIds;
  final Set<String> knownPeriodIds;

  Json toJson() => {
    'accountId': accountId,
    'offerId': offerId,
    'sentAt': sentAt.toUtc().toIso8601String(),
    'transactions': [...knownTransactionIds],
    'periods': [...knownPeriodIds],
  };

  static PendingPurchase? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final json = raw.cast<String, Object?>();
    final account = json.str('accountId');
    final offer = json.integer('offerId');
    final sent = json.date('sentAt');
    if (account == null || offer == null || sent == null) return null;
    return PendingPurchase(
      accountId: account,
      offerId: offer,
      sentAt: sent,
      knownTransactionIds: json.strs('transactions').toSet(),
      knownPeriodIds: json.strs('periods').toSet(),
    );
  }
}

enum Settlement { confirmed, refuted, unknown }

/// Settles [p] from a fresh read of `transactions` and `subscriptions`
/// (docs/api.md §4.4, "Achat"): a new charge or a new period of the offer
/// confirms it; nothing after [settleWindow] refutes it.
Settlement settlePurchase(
  PendingPurchase p, {
  required List<Transaction> transactions,
  required List<Subscription> subscriptions,
  required DateTime now,
}) {
  final earliest = p.sentAt.subtract(settleWindow);
  bool recent(DateTime? t) => t == null || !t.isBefore(earliest);
  for (final t in transactions) {
    if (!p.knownTransactionIds.contains(t.id) && t.offerId == p.offerId && recent(t.createdAt)) {
      return Settlement.confirmed;
    }
  }
  for (final s in subscriptions) {
    for (final period in s.periods) {
      if (!p.knownPeriodIds.contains(period.id) &&
          period.offerId == p.offerId &&
          recent(period.createdAt)) {
        return Settlement.confirmed;
      }
    }
  }
  return now.difference(p.sentAt) >= settleWindow ? Settlement.refuted : Settlement.unknown;
}

// ---------------------------------------------------------------------------
// Purchase step machine

sealed class PurchaseState {
  const PurchaseState();
}

final class PurchaseIdle extends PurchaseState {
  const PurchaseIdle();
}

final class PurchaseQuoting extends PurchaseState {
  const PurchaseQuoting(this.tickets);
  final int tickets;
}

final class PurchaseQuoteFailed extends PurchaseState {
  const PurchaseQuoteFailed(this.failure);
  final AppFailure failure;
}

/// Price known; the only state from which a purchase is sent.
final class PurchaseQuoted extends PurchaseState {
  const PurchaseQuoted(this.quote, this.tickets);
  final Quote quote;
  final int tickets;

  /// Cents.
  int get total => quoteTotal(quote, tickets);
}

final class PurchaseSending extends PurchaseState {
  const PurchaseSending(this.quote, this.tickets);
  final Quote quote;
  final int tickets;
}

final class PurchaseSucceeded extends PurchaseState {
  const PurchaseSucceeded();
}

/// Certainly not bought; the user may try again.
final class PurchaseRefused extends PurchaseState {
  const PurchaseRefused(this.failure);
  final AppFailure failure;
}

/// Reading back to settle an uncertain purchase.
final class PurchaseVerifying extends PurchaseState {
  const PurchaseVerifying(this.pending);
  final PendingPurchase pending;
}

/// Still unknown after a read-back: buying stays blocked.
final class PurchaseUnsettled extends PurchaseState {
  const PurchaseUnsettled(this.pending, [this.failure]);
  final PendingPurchase pending;

  /// The read-back failure, when the check itself failed.
  final AppFailure? failure;
}

/// The read-back found nothing after [settleWindow]: not bought.
final class PurchaseRefuted extends PurchaseState {
  const PurchaseRefuted();
}

sealed class PurchaseEvent {
  const PurchaseEvent();
}

final class QuoteAsked extends PurchaseEvent {
  const QuoteAsked(this.tickets);
  final int tickets;
}

final class QuoteAnswered extends PurchaseEvent {
  const QuoteAnswered(this.quote);
  final Quote quote;
}

final class QuoteFailed extends PurchaseEvent {
  const QuoteFailed(this.failure);
  final AppFailure failure;
}

/// The user confirmed the payment.
final class PayAsked extends PurchaseEvent {
  const PayAsked();
}

final class PurchaseSent extends PurchaseEvent {
  const PurchaseSent(this.outcome, this.pending);
  final ProcessOutcome outcome;
  final PendingPurchase pending;
}

/// A read needed before sending (terms version, snapshot) failed: nothing
/// was sent.
final class NotSent extends PurchaseEvent {
  const NotSent(this.failure);
  final AppFailure failure;
}

final class CheckAsked extends PurchaseEvent {
  const CheckAsked();
}

final class PurchaseChecked extends PurchaseEvent {
  const PurchaseChecked(this.settlement);
  final Settlement settlement;
}

final class CheckFailed extends PurchaseEvent {
  const CheckFailed(this.failure);
  final AppFailure failure;
}

/// A pending purchase of this account was found in storage.
final class PendingFound extends PurchaseEvent {
  const PendingFound(this.pending);
  final PendingPurchase pending;
}

/// The purchase steps. A purchase is sent only from [PurchaseQuoted], once;
/// an uncertain one blocks every new quote and payment until a read-back
/// settles it (docs/api.md §4.4). Events that do not apply to the current
/// state (late answers) leave it unchanged.
PurchaseState reducePurchase(PurchaseState s, PurchaseEvent e) => switch ((s, e)) {
  (
    PurchaseIdle() ||
        PurchaseQuoteFailed() ||
        PurchaseQuoted() ||
        PurchaseRefused() ||
        PurchaseRefuted(),
    QuoteAsked(:final tickets),
  ) =>
    PurchaseQuoting(tickets),
  (PurchaseQuoting(:final tickets), QuoteAnswered(:final quote)) => PurchaseQuoted(quote, tickets),
  (PurchaseQuoting(), QuoteFailed(:final failure)) => PurchaseQuoteFailed(failure),
  (PurchaseQuoted(:final quote, :final tickets), PayAsked()) => PurchaseSending(quote, tickets),
  (PurchaseSending(), PurchaseSent(:final outcome, :final pending)) => switch (outcome) {
    ProcessSucceeded() => const PurchaseSucceeded(),
    ProcessRefused(:final failure) => PurchaseRefused(failure),
    ProcessUncertain() => PurchaseVerifying(pending),
  },
  (PurchaseSending(), NotSent(:final failure)) => PurchaseRefused(failure),
  (PurchaseUnsettled(:final pending), CheckAsked()) => PurchaseVerifying(pending),
  (PurchaseVerifying(:final pending), PurchaseChecked(:final settlement)) => switch (settlement) {
    Settlement.confirmed => const PurchaseSucceeded(),
    Settlement.refuted => const PurchaseRefuted(),
    Settlement.unknown => PurchaseUnsettled(pending),
  },
  (PurchaseVerifying(:final pending), CheckFailed(:final failure)) => PurchaseUnsettled(
    pending,
    failure,
  ),
  (PurchaseSending() || PurchaseVerifying(), PendingFound()) => s,
  (_, PendingFound(:final pending)) => PurchaseVerifying(pending),
  _ => s,
};

// ---------------------------------------------------------------------------
// Card registration

enum CardResult { registered, cancelled, refused, uncertain }

/// The outcome of `REGISTER_PAYMENT_METHOD` (docs/api.md §6.5 step 4): a
/// cancelled Worldline page answers `pay.exception.checkout.payment-infos.not.found`.
CardResult cardResult(ProcessOutcome o) => switch (o) {
  ProcessSucceeded() => CardResult.registered,
  ProcessRefused(:final failure) when failure.apiError == ApiError.checkoutNotFound =>
    CardResult.cancelled,
  ProcessRefused() => CardResult.refused,
  ProcessUncertain() => CardResult.uncertain,
};

/// Whether [after] (read back) shows a newly registered card compared with
/// [before]: valid, and a different number, expiry or update time.
bool cardChanged(PaymentMethodInfo? before, PaymentMethodInfo after) {
  if (!after.isValid) return false;
  if (before == null || !before.isValid) return true;
  return before.maskedCardNumber != after.maskedCardNumber ||
      before.cardExpiration != after.cardExpiration ||
      before.updatedAt != after.updatedAt;
}

/// Whether the hosted page navigates back to [returnUrl] (docs/api.md §6.5
/// step 3): same host, and the path of [returnUrl] or below. Worldline adds
/// its own query parameters; the URL says nothing of the result.
bool isCheckoutReturn(Uri navigation, Uri returnUrl) {
  if (navigation.scheme != 'https' && navigation.scheme != 'http') return false;
  if (navigation.host.toLowerCase() != returnUrl.host.toLowerCase()) return false;
  final base = returnUrl.path.endsWith('/')
      ? returnUrl.path.substring(0, returnUrl.path.length - 1)
      : returnUrl.path;
  if (base.isEmpty) return true;
  final path = navigation.path;
  return path == base || path.startsWith('$base/');
}
