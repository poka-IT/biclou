import 'package:biclou/core/format.dart';
import 'package:biclou/data/account/models/common.dart';
import 'package:biclou/data/account/models/payment.dart';
import 'package:biclou/data/account/models/process.dart';
import 'package:biclou/data/account/models/subscription.dart';
import 'package:biclou/features/offers/offers_screen.dart';
import 'package:biclou/features/offers/routes.dart';
import 'package:biclou/ui/widgets/sign_in_required.dart';
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import '../../state/activity_fakes.dart';
import '../activity/harness.dart';

/// Midnight UTC of the UTC day: the local date stamped as UTC is a day
/// ahead between local midnight and UTC midnight.
DateTime _day(DateTime t) {
  final u = t.toUtc();
  return DateTime.utc(u.year, u.month, u.day);
}

Subscription _yearly() {
  final today = _day(clock.now());
  return Subscription(
    id: 'sub-1',
    type: PlanType.lt,
    displayRef: 'A-123',
    periods: [
      SubscriptionPeriod(
        id: 'p-1',
        offerId: yearlyOfferId,
        validityStart: today.subtract(const Duration(days: 30)),
        validityEnd: today.add(const Duration(days: 200)),
      ),
    ],
  );
}

void main() {
  setUpAll(() => initializeDateFormatting('fr'));

  late FakeAccountApi api;

  setUp(() => api = FakeAccountApi());

  Future<void> pumpOffers(
    WidgetTester tester,
    String location, {
    bool signedIn = true,
    List<RouteBase>? routes,
  }) => pumpRoutes(
    tester,
    location: location,
    routes: routes ?? offersRoutes,
    overrides: activityOverrides(api: api, signedIn: signedIn),
  );

  testWidgets('signed out: the offers on sale, and buying asks to sign in', (tester) async {
    await pumpOffers(tester, '/offers', signedIn: false);
    expect(find.text('Connectez-vous pour acheter'), findsOneWidget);
    expect(find.text('Liberté 1 trajet'), findsOneWidget);
    expect(find.text('Au quotidien Essentiel'), findsOneWidget);

    await tester.tap(find.text('Liberté 1 trajet'));
    await tester.pumpAndSettle();
    expect(find.byType(SignInRequired), findsOneWidget);
    expect(api.quotes, isEmpty);
  });

  testWidgets('signed in: the plan, the masked card, the pre-authorisation, the owned offer', (
    tester,
  ) async {
    api
      ..subscriptionList = [_yearly()]
      ..paymentValue = PaymentMethodInfo(
        isValid: true,
        maskedCardNumber: '************7061',
        cardExpiration: DateTime.utc(2027, 12, 31),
      );
    await pumpOffers(tester, '/offers');
    expect(find.text('VOTRE FORMULE'), findsOneWidget);
    expect(find.text('Active'), findsOneWidget);
    expect(find.text('encore 200 jours'), findsOneWidget);
    expect(find.text('Contrat A-123'), findsOneWidget);
    expect(find.text('•••• 7061'), findsOneWidget);
    expect(find.text('Expire le 31/12/2027'), findsOneWidget);
    expect(find.textContaining('Pré-autorisation demandée sur la carte'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Votre formule'), 300);
    expect(find.text('Votre formule'), findsOneWidget);
  });

  testWidgets('a yearly plan is left to the operator website', (tester) async {
    await pumpOffers(tester, '/offers/offer/$yearlyOfferId');
    expect(find.text("Achat sur le site de l'opérateur"), findsOneWidget);
    expect(find.text('Ouvrir le site de vélôToulouse'), findsOneWidget);
    expect(api.quotes, isEmpty);
  });

  testWidgets('a ticket: quoted on open, paid once after the terms are accepted', (tester) async {
    api.paymentValue = const PaymentMethodInfo(isValid: true, maskedCardNumber: '************7061');
    await pumpOffers(tester, '/offers/offer/$ticketOfferId');
    await tester.pump();
    expect(api.quotes, hasLength(1));
    expect(find.text('Total'), findsOneWidget);

    final pay = find.widgetWithText(FilledButton, 'Payer ${Fmt.money(100)}');
    expect(pay, findsOneWidget);
    expect(tester.widget<FilledButton>(pay).onPressed, isNull, reason: 'terms not accepted yet');

    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    await tester.tap(pay);
    await tester.tap(pay);
    await tester.pump();
    await tester.pump();
    await tester.pump();
    expect(api.processes, hasLength(1));
    expect(api.processes.single.type, ProcessType.shortTermSubscription);
    expect(find.text('Achat confirmé'), findsOneWidget);
  });

  testWidgets('a ticket without a card asks for one before paying', (tester) async {
    await pumpOffers(tester, '/offers/offer/$ticketOfferId');
    await tester.pump();
    expect(find.text('Carte bancaire nécessaire'), findsOneWidget);
    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Payer ${Fmt.money(100)}'))
          .onPressed,
      isNull,
    );
  });

  testWidgets('changing the card: hosted page, return, then one registration', (tester) async {
    api.paymentValue = const PaymentMethodInfo(isValid: true, maskedCardNumber: '************7061');
    // The hosted page is a WebView; here it comes back at once.
    final routes = [
      GoRoute(
        path: '/offers',
        builder: (_, _) => const OffersScreen(contract: 'toulouse'),
        routes: [
          GoRoute(
            path: 'checkout',
            builder: (context, _) => Scaffold(
              body: TextButton(onPressed: () => context.pop(true), child: const Text('RETURN')),
            ),
          ),
        ],
      ),
    ];
    await pumpOffers(tester, '/offers', routes: routes);
    await tester.tap(find.text('Modifier'));
    await tester.pumpAndSettle();
    expect(api.checkouts, ['https://www.velo.toulouse.fr/']);
    expect(api.processes, isEmpty, reason: 'nothing is sent before the page comes back');

    await tester.tap(find.text('RETURN'));
    await tester.pumpAndSettle();
    expect(api.processes, hasLength(1));
    expect(api.processes.single.type, ProcessType.registerPaymentMethod);
    expect(api.processes.single.parameters['checkoutId'], 'chk-1');
    expect(find.text('Carte enregistrée.'), findsOneWidget);
  });

  testWidgets('closing the hosted page sends nothing', (tester) async {
    api.paymentValue = const PaymentMethodInfo(isValid: true, maskedCardNumber: '************7061');
    final routes = [
      GoRoute(
        path: '/offers',
        builder: (_, _) => const OffersScreen(contract: 'toulouse'),
        routes: [
          GoRoute(
            path: 'checkout',
            builder: (context, _) => Scaffold(
              body: TextButton(onPressed: () => context.pop(false), child: const Text('CLOSE')),
            ),
          ),
        ],
      ),
    ];
    await pumpOffers(tester, '/offers', routes: routes);
    await tester.tap(find.text('Modifier'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('CLOSE'));
    await tester.pumpAndSettle();
    expect(api.processes, isEmpty);
  });
}
