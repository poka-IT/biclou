import 'package:biclou/core/error/error_codes.dart';
import 'package:biclou/core/error/failure.dart';
import 'package:biclou/data/account/models/offer.dart';
import 'package:biclou/data/account/models/payment.dart';
import 'package:biclou/data/account/models/process.dart';
import 'package:biclou/data/account/models/subscription.dart';
import 'package:biclou/data/api/api_client.dart';
import 'package:biclou/domain/purchase.dart';
import 'package:flutter_test/flutter_test.dart';

final _sentAt = DateTime.utc(2026, 12, 12, 10);

PendingPurchase _pending() => PendingPurchase(
  accountId: 'acc',
  offerId: 1100801,
  sentAt: _sentAt,
  knownTransactionIds: const {'tx-old'},
  knownPeriodIds: const {'p-old'},
);

AppFailure _failure([FailureKind kind = FailureKind.uncertain]) => AppFailure(kind, code: 'x');

void main() {
  group('classifyProcess', () {
    test('a process that ran without error succeeded', () {
      final o = classifyProcess(const WriteOk(ProcessResult(executionId: 'e')), 'purchase');
      expect(o, isA<ProcessSucceeded>());
    });

    test('inError is a certain refusal carrying the process code', () {
      final o = classifyProcess(
        const WriteOk(
          ProcessResult(
            inError: true,
            error: ProcessError(
              message: '404:pay.exception.checkout.payment-infos.not.found:Payment Infos cannot be found',
            ),
          ),
        ),
        'card',
      );
      expect(o, isA<ProcessRefused>());
      expect((o as ProcessRefused).failure.apiError, ApiError.checkoutNotFound);
    });

    test('toResume (3-D Secure awaited) leaves the outcome uncertain', () {
      final o = classifyProcess(const WriteOk(ProcessResult(toResume: true)), 'purchase');
      expect(o, isA<ProcessUncertain>());
      expect((o as ProcessUncertain).failure.kind, FailureKind.uncertain);
    });

    test('a certain write failure is a refusal, an uncertain one stays uncertain', () {
      expect(
        classifyProcess(WriteFailed(_failure(FailureKind.business), certain: true), 'p'),
        isA<ProcessRefused>(),
      );
      expect(
        classifyProcess(WriteFailed(_failure(), certain: false), 'p'),
        isA<ProcessUncertain>(),
      );
    });
  });

  group('settlePurchase', () {
    test('a new transaction for the offer confirms it', () {
      final s = settlePurchase(
        _pending(),
        transactions: [
          Transaction(
            id: 'tx-new',
            offerId: 1100801,
            createdAt: _sentAt.add(const Duration(seconds: 3)),
          ),
        ],
        subscriptions: const [],
        now: _sentAt.add(const Duration(seconds: 20)),
      );
      expect(s, Settlement.confirmed);
    });

    test('a new period of the offer confirms it', () {
      final s = settlePurchase(
        _pending(),
        transactions: const [],
        subscriptions: const [
          Subscription(
            id: 's',
            periods: [SubscriptionPeriod(id: 'p-new', offerId: 1100801)],
          ),
        ],
        now: _sentAt.add(const Duration(seconds: 20)),
      );
      expect(s, Settlement.confirmed);
    });

    test('what was there before, another offer, or an older charge confirm nothing', () {
      final s = settlePurchase(
        _pending(),
        transactions: [
          const Transaction(id: 'tx-old', offerId: 1100801),
          Transaction(id: 'tx-other', offerId: 42, createdAt: _sentAt),
          Transaction(
            id: 'tx-before',
            offerId: 1100801,
            createdAt: _sentAt.subtract(const Duration(hours: 1)),
          ),
        ],
        subscriptions: const [
          Subscription(
            id: 's',
            periods: [SubscriptionPeriod(id: 'p-old', offerId: 1100801)],
          ),
        ],
        now: _sentAt.add(const Duration(seconds: 20)),
      );
      expect(s, Settlement.unknown);
    });

    test('nothing after two minutes refutes it', () {
      final s = settlePurchase(
        _pending(),
        transactions: const [],
        subscriptions: const [],
        now: _sentAt.add(const Duration(minutes: 2)),
      );
      expect(s, Settlement.refuted);
    });
  });

  group('PendingPurchase', () {
    test('round-trips through JSON', () {
      final back = PendingPurchase.fromJson(_pending().toJson());
      expect(back?.accountId, 'acc');
      expect(back?.offerId, 1100801);
      expect(back?.sentAt, _sentAt);
      expect(back?.knownTransactionIds, {'tx-old'});
      expect(back?.knownPeriodIds, {'p-old'});
    });

    test('garbage reads as nothing pending', () {
      expect(PendingPurchase.fromJson(const {'offerId': 'x'}), isNull);
      expect(PendingPurchase.fromJson(null), isNull);
    });

    test('snapshot collects the ids already present', () {
      final p = PendingPurchase.snapshot(
        accountId: 'acc',
        offerId: 1,
        sentAt: _sentAt,
        transactions: const [Transaction(id: 't1')],
        subscriptions: const [
          Subscription(
            id: 's',
            periods: [
              SubscriptionPeriod(id: 'p1'),
              SubscriptionPeriod(id: 'p2'),
            ],
          ),
        ],
      );
      expect(p.knownTransactionIds, {'t1'});
      expect(p.knownPeriodIds, {'p1', 'p2'});
    });
  });

  group('reducePurchase', () {
    const quote = Quote(finalPrice: 100, initialPrice: 100);

    test('quote then pay then success', () {
      PurchaseState s = const PurchaseIdle();
      s = reducePurchase(s, const QuoteAsked(1));
      expect(s, isA<PurchaseQuoting>());
      s = reducePurchase(s, const QuoteAnswered(quote));
      expect(s, isA<PurchaseQuoted>());
      expect((s as PurchaseQuoted).total, 100);
      s = reducePurchase(s, const PayAsked());
      expect(s, isA<PurchaseSending>());
      s = reducePurchase(s, PurchaseSent(const ProcessSucceeded(ProcessResult()), _pending()));
      expect(s, isA<PurchaseSucceeded>());
    });

    test('pay is accepted only from a quote: never a second send', () {
      final sending = reducePurchase(const PurchaseQuoted(quote, 1), const PayAsked());
      expect(sending, isA<PurchaseSending>());
      expect(reducePurchase(sending, const PayAsked()), same(sending));
      final verifying = PurchaseVerifying(_pending());
      expect(reducePurchase(verifying, const PayAsked()), same(verifying));
      final unsettled = PurchaseUnsettled(_pending());
      expect(reducePurchase(unsettled, const PayAsked()), same(unsettled));
      expect(reducePurchase(unsettled, const QuoteAsked(1)), same(unsettled));
      expect(reducePurchase(const PurchaseSucceeded(), const PayAsked()), isA<PurchaseSucceeded>());
    });

    test('a refusal lets the user try again, an uncertain send goes to verification', () {
      const sending = PurchaseSending(quote, 1);
      final refused = reducePurchase(
        sending,
        PurchaseSent(ProcessRefused(_failure(FailureKind.business)), _pending()),
      );
      expect(refused, isA<PurchaseRefused>());
      expect(reducePurchase(refused, const QuoteAsked(1)), isA<PurchaseQuoting>());
      final uncertain = reducePurchase(
        sending,
        PurchaseSent(ProcessUncertain(_failure()), _pending()),
      );
      expect(uncertain, isA<PurchaseVerifying>());
    });

    test('verification settles it', () {
      final v = PurchaseVerifying(_pending());
      expect(
        reducePurchase(v, const PurchaseChecked(Settlement.confirmed)),
        isA<PurchaseSucceeded>(),
      );
      expect(reducePurchase(v, const PurchaseChecked(Settlement.refuted)), isA<PurchaseRefuted>());
      final u = reducePurchase(v, const PurchaseChecked(Settlement.unknown));
      expect(u, isA<PurchaseUnsettled>());
      expect(reducePurchase(u, const CheckAsked()), isA<PurchaseVerifying>());
      expect(
        reducePurchase(
          reducePurchase(v, const PurchaseChecked(Settlement.refuted)),
          const QuoteAsked(1),
        ),
        isA<PurchaseQuoting>(),
      );
    });

    test('a failed verification read keeps the purchase unsettled', () {
      final u = reducePurchase(
        PurchaseVerifying(_pending()),
        CheckFailed(_failure(FailureKind.offline)),
      );
      expect(u, isA<PurchaseUnsettled>());
      expect((u as PurchaseUnsettled).failure?.kind, FailureKind.offline);
    });

    test('a pending purchase found at start is verified first', () {
      expect(
        reducePurchase(const PurchaseIdle(), PendingFound(_pending())),
        isA<PurchaseVerifying>(),
      );
      expect(
        reducePurchase(const PurchaseSending(quote, 1), PendingFound(_pending())),
        isA<PurchaseSending>(),
      );
    });

    test('stale answers are ignored', () {
      expect(reducePurchase(const PurchaseIdle(), const QuoteAnswered(quote)), isA<PurchaseIdle>());
      expect(
        reducePurchase(
          const PurchaseIdle(),
          PurchaseSent(const ProcessSucceeded(ProcessResult()), _pending()),
        ),
        isA<PurchaseIdle>(),
      );
      expect(
        reducePurchase(const PurchaseIdle(), const PurchaseChecked(Settlement.confirmed)),
        isA<PurchaseIdle>(),
      );
    });

    test('a failure before sending (terms, snapshot) is a certain refusal', () {
      final s = reducePurchase(
        const PurchaseSending(quote, 1),
        NotSent(_failure(FailureKind.offline)),
      );
      expect(s, isA<PurchaseRefused>());
      expect(
        reducePurchase(PurchaseVerifying(_pending()), NotSent(_failure())),
        isA<PurchaseVerifying>(),
      );
    });

    test('a quote failure can be retried', () {
      final f = reducePurchase(
        const PurchaseQuoting(1),
        QuoteFailed(_failure(FailureKind.offline)),
      );
      expect(f, isA<PurchaseQuoteFailed>());
      expect(reducePurchase(f, const QuoteAsked(2)), isA<PurchaseQuoting>());
    });
  });

  group('card registration', () {
    test('a cancelled Worldline page, a refused card, a registered card', () {
      expect(cardResult(const ProcessSucceeded(ProcessResult())), CardResult.registered);
      expect(
        cardResult(
          ProcessRefused(
            AppFailure(
              FailureKind.business,
              code: 'pay.exception.checkout.payment-infos.not.found',
            ),
          ),
        ),
        CardResult.cancelled,
      );
      expect(
        cardResult(
          ProcessRefused(
            AppFailure(FailureKind.business, code: 'throwExceptionAction.general.exception'),
          ),
        ),
        CardResult.refused,
      );
      expect(cardResult(ProcessUncertain(_failure())), CardResult.uncertain);
    });

    test('a card changed when the method is valid and differs from before', () {
      final before = PaymentMethodInfo(
        isValid: true,
        maskedCardNumber: '****1111',
        updatedAt: DateTime.utc(2026),
      );
      final same = PaymentMethodInfo(
        isValid: true,
        maskedCardNumber: '****1111',
        updatedAt: DateTime.utc(2026),
      );
      final updated = PaymentMethodInfo(
        isValid: true,
        maskedCardNumber: '****1111',
        updatedAt: DateTime.utc(2026, 12),
      );
      final other = PaymentMethodInfo(
        isValid: true,
        maskedCardNumber: '****2222',
        updatedAt: DateTime.utc(2026),
      );
      expect(cardChanged(before, same), isFalse);
      expect(cardChanged(before, updated), isTrue);
      expect(cardChanged(before, other), isTrue);
      expect(cardChanged(null, other), isTrue);
      expect(cardChanged(null, const PaymentMethodInfo()), isFalse);
    });

    test('the return to returnUrl is recognised, Worldline pages are not', () {
      final ret = Uri.parse('https://www.velo.toulouse.fr/');
      expect(
        isCheckoutReturn(
          Uri.parse('https://www.velo.toulouse.fr/?RETURNMAC=x&hostedCheckoutId=1'),
          ret,
        ),
        isTrue,
      );
      expect(isCheckoutReturn(Uri.parse('https://WWW.velo.toulouse.fr/fr/accueil'), ret), isTrue);
      expect(
        isCheckoutReturn(
          Uri.parse('https://payment.direct.worldline-solutions.com/hostedcheckout/x'),
          ret,
        ),
        isFalse,
      );
      expect(isCheckoutReturn(Uri.parse('https://velo.toulouse.fr.evil.example/'), ret), isFalse);
      final withPath = Uri.parse('https://example.org/pay/return');
      expect(isCheckoutReturn(Uri.parse('https://example.org/pay/return?x=1'), withPath), isTrue);
      expect(isCheckoutReturn(Uri.parse('https://example.org/other'), withPath), isFalse);
    });
  });
}
