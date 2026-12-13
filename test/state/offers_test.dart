import 'dart:convert';

import 'package:biclou/core/kv_store.dart';
import 'package:biclou/core/pref_keys.dart';
import 'package:biclou/data/account/models/common.dart';
import 'package:biclou/data/account/models/offer.dart';
import 'package:biclou/data/account/models/payment.dart';
import 'package:biclou/data/account/models/process.dart';
import 'package:biclou/data/account/models/subscription.dart';
import 'package:biclou/data/api/api_client.dart';
import 'package:biclou/domain/purchase.dart';
import 'package:biclou/state/offers.dart';
import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';
import 'activity_fakes.dart';

const _browser = BrowserInfo(screenWidth: 390, screenHeight: 844, timeZoneOffset: -60);

final _ticket = testOffers.firstWhere((o) => o.id == ticketOfferId);

void main() {
  late FakeAccountApi api;
  late MemoryKeyValueStore prefs;

  ProviderContainer container({bool signedIn = true, FakeContentApi? content}) {
    final c = testContainer(
      overrides: [
        ...seamOverrides(cache: MemoryDiskCache(), prefs: prefs),
        ...activityOverrides(api: api, content: content, signedIn: signedIn),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  setUp(() {
    api = FakeAccountApi();
    prefs = MemoryKeyValueStore();
  });

  group('offers list', () {
    test('signed out: the public catalogue, nothing account-specific', () async {
      final c = container(signedIn: false);
      final sections = await c.read(offerSectionsViewProvider('toulouse').future);
      expect(sections.map((s) => s.group?.id), [1, 2]);
      expect(sections[1].entries.single.eligibility, isNull);
      expect(c.read(accountPlansProvider('toulouse')).value, isNull);
    });

    test('signed in: owned plan, eligibility and availability', () async {
      api.subscriptionList = [
        Subscription(
          id: 's1',
          type: PlanType.lt,
          periods: [
            SubscriptionPeriod(
              id: 'p1',
              offerId: yearlyOfferId,
              validityStart: clock.now().subtract(const Duration(days: 10)),
              validityEnd: clock.now().add(const Duration(days: 300)),
            ),
          ],
        ),
      ];
      api.availableIds = [ticketOfferId];
      api.eligibility = {
        1: [
          const OfferEligibility(
            offerId: yearlyOfferId,
            eligible: false,
            detail: EligibilityDetail.alreadyValidSubscription,
          ),
        ],
      };
      final c = container();
      final sections = await c.read(offerSectionsViewProvider('toulouse').future);
      final yearly = sections[0].entries.single;
      expect(yearly.owned, isTrue);
      expect(yearly.eligibility?.detail, EligibilityDetail.alreadyValidSubscription);
      expect(sections[1].entries.single.available, isTrue);

      c.listen(offerCatalogProvider('toulouse'), (_, _) {});
      final plans = (await c.read(accountPlansProvider('toulouse').future))!;
      expect(plans.current.single.offer?.title, 'Au quotidien Essentiel');
    });

    test('a failed eligibility read keeps the offers', () async {
      api.eligibilityError = offline();
      final c = container();
      final sections = await c.read(offerSectionsViewProvider('toulouse').future);
      expect(sections, hasLength(2));
      expect(sections[0].entries.single.eligibility, isNull);
    });

    test('a failed catalogue fails the list', () async {
      final c = container(content: FakeContentApi(offersError: offline()));
      await expectLater(c.read(offerSectionsViewProvider('toulouse').future), throwsA(anything));
    });
  });

  group('purchase', () {
    Future<ProviderContainer> quoted() async {
      api.paymentValue = const PaymentMethodInfo(
        isValid: true,
        maskedCardNumber: '************4242',
      );
      final c = container();
      c.listen(purchaseFlowProvider(ticketOfferId), (_, _) {});
      c.listen(paymentMethodInfoProvider, (_, _) {});
      await c.read(paymentMethodInfoProvider.future);
      await c.read(purchaseFlowProvider(ticketOfferId).notifier).quote(_ticket, 1);
      expect(c.read(purchaseFlowProvider(ticketOfferId)), isA<PurchaseQuoted>());
      expect(api.quotes.single.badgeId, 1100401);
      return c;
    }

    test('quote, pay: one process with the offer, badge and terms, nothing left pending', () async {
      final c = await quoted();
      await c.read(purchaseFlowProvider(ticketOfferId).notifier).pay(_ticket, _browser);
      expect(c.read(purchaseFlowProvider(ticketOfferId)), isA<PurchaseSucceeded>());
      final p = api.processes.single;
      expect(p.type, ProcessType.shortTermSubscription);
      expect(p.parameters['offerId'], ProcessFormat.long(ticketOfferId));
      expect(p.parameters['badgeId'], ProcessFormat.long(1100401));
      expect(p.parameters['badgeType'], 'EXTERNAL');
      expect(p.parameters['cgauVersion'], '6.1');
      expect(p.parameters.containsKey('nbTickets'), isFalse);
      expect(prefs.getString(PrefKeys.pendingPurchase), isNull);
    });

    test('a double tap sends a single purchase', () async {
      final c = await quoted();
      final notifier = c.read(purchaseFlowProvider(ticketOfferId).notifier);
      await Future.wait([notifier.pay(_ticket, _browser), notifier.pay(_ticket, _browser)]);
      expect(api.processes, hasLength(1));
    });

    test('a refused purchase (inError) is certain and clears the pending record', () async {
      api.onProcess = (_) => const WriteOk(
        ProcessResult(
          inError: true,
          error: ProcessError(code: 'throwExceptionAction.general.exception'),
        ),
      );
      final c = await quoted();
      await c.read(purchaseFlowProvider(ticketOfferId).notifier).pay(_ticket, _browser);
      expect(c.read(purchaseFlowProvider(ticketOfferId)), isA<PurchaseRefused>());
      expect(prefs.getString(PrefKeys.pendingPurchase), isNull);
    });

    test('an uncertain purchase is kept, read back, and never sent again', () async {
      api.onProcess = (_) => WriteFailed(offline(), certain: false);
      final c = await quoted();
      final notifier = c.read(purchaseFlowProvider(ticketOfferId).notifier);
      await notifier.pay(_ticket, _browser);
      // Nothing shows yet: unsettled, and saved.
      expect(c.read(purchaseFlowProvider(ticketOfferId)), isA<PurchaseUnsettled>());
      expect(
        PendingPurchase.fromJson(jsonDecode(prefs.getString(PrefKeys.pendingPurchase)!))?.offerId,
        ticketOfferId,
      );

      // Neither a new quote nor a payment goes out.
      await notifier.quote(_ticket, 1);
      await notifier.pay(_ticket, _browser);
      expect(api.processes, hasLength(1));
      expect(api.quotes, hasLength(1));

      // The charge appears: confirmed.
      api.transactionList = [
        Transaction(id: 'tx-new', offerId: ticketOfferId, createdAt: clock.now()),
      ];
      await notifier.check();
      expect(c.read(purchaseFlowProvider(ticketOfferId)), isA<PurchaseSucceeded>());
      expect(prefs.getString(PrefKeys.pendingPurchase), isNull);
      expect(api.processes, hasLength(1));
    });

    test('a pending purchase found at start is verified, and refuted after the window', () async {
      final sentAt = DateTime.utc(2026, 12, 12, 10);
      await prefs.setString(
        PrefKeys.pendingPurchase,
        jsonEncode(
          PendingPurchase(
            accountId: 'acc-1',
            offerId: ticketOfferId,
            sentAt: sentAt,
            knownTransactionIds: const {},
            knownPeriodIds: const {},
          ).toJson(),
        ),
      );
      await withClock(Clock.fixed(sentAt.add(const Duration(minutes: 5))), () async {
        final c = container();
        c.listen(purchaseFlowProvider(ticketOfferId), (_, _) {});
        expect(c.read(purchaseFlowProvider(ticketOfferId)), isA<PurchaseVerifying>());
        await settle();
        await settle();
        expect(c.read(purchaseFlowProvider(ticketOfferId)), isA<PurchaseRefuted>());
        expect(prefs.getString(PrefKeys.pendingPurchase), isNull);
      });
      expect(api.processes, isEmpty);
    });

    test("another account's pending purchase is not this one's", () async {
      await prefs.setString(
        PrefKeys.pendingPurchase,
        jsonEncode(
          PendingPurchase(
            accountId: 'someone-else',
            offerId: ticketOfferId,
            sentAt: DateTime.utc(2026),
            knownTransactionIds: const {},
            knownPeriodIds: const {},
          ).toJson(),
        ),
      );
      final c = container();
      expect(c.read(purchaseFlowProvider(ticketOfferId)), isA<PurchaseIdle>());
    });
  });

  group('card registration', () {
    test('opens a checkout coming back to the contract site', () async {
      final c = container();
      c.listen(cardRegistrationProvider, (_, _) {});
      final session = await c
          .read(cardRegistrationProvider.notifier)
          .open('https://www.velo.toulouse.fr/');
      expect(session?.id, 'chk-1');
      expect(api.checkouts, ['https://www.velo.toulouse.fr/']);
    });

    test('a cancelled page registers nothing', () async {
      api.onProcess = (_) => const WriteOk(
        ProcessResult(
          inError: true,
          error: ProcessError(message: '404:pay.exception.checkout.payment-infos.not.found:x'),
        ),
      );
      final c = container();
      c.listen(cardRegistrationProvider, (_, _) {});
      final r = await c
          .read(cardRegistrationProvider.notifier)
          .confirm(const CheckoutSession(id: 'chk-1', redirectUrl: 'https://x'), _browser);
      expect(r, CardResult.cancelled);
      expect(api.processes.single.type, ProcessType.registerPaymentMethod);
      expect(api.processes.single.parameters['checkoutId'], 'chk-1');
    });

    test('an uncertain answer is settled by reading the card back', () async {
      api.onProcess = (_) => WriteFailed(offline(), certain: false);
      final c = container();
      c.listen(cardRegistrationProvider, (_, _) {});
      c.listen(paymentMethodInfoProvider, (_, _) {});
      await c.read(paymentMethodInfoProvider.future);
      api.paymentValue = const PaymentMethodInfo(
        isValid: true,
        maskedCardNumber: '************7061',
      );
      final r = await c
          .read(cardRegistrationProvider.notifier)
          .confirm(const CheckoutSession(id: 'chk-1', redirectUrl: 'https://x'), _browser);
      expect(r, CardResult.registered);
      expect(api.processes, hasLength(1));
    });
  });

  test('balance and payment method are null when signed out', () async {
    final c = container(signedIn: false);
    expect(await c.read(accountBalanceProvider.future), isNull);
    expect(await c.read(paymentMethodInfoProvider.future), isNull);
    expect(await c.read(accountSubscriptionsProvider.future), isEmpty);
  });
}
