import 'package:biclou/core/format.dart';
import 'package:biclou/data/account/models/common.dart';
import 'package:biclou/data/account/models/payment.dart';
import 'package:biclou/data/account/models/stats.dart';
import 'package:biclou/data/account/models/trip.dart';
import 'package:biclou/features/activity/routes.dart';
import 'package:biclou/ui/widgets/sign_in_required.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../state/activity_fakes.dart';
import 'harness.dart';

Trip _trip(
  String id,
  DateTime start, {
  required int minutes,
  TripBikeType bike = TripBikeType.electric,
}) => Trip(
  id: id,
  status: TripStatus.finished,
  startedAt: start,
  endedAt: start.add(Duration(minutes: minutes)),
  durationMinutes: minutes,
  bikeType: bike,
  startStationName: '2002 - SAINT-SERNIN',
  endStationName: '2001 - CAPITOLE',
  price: 100,
);

Sale _sale(String tripId, PaymentStatus status) => Sale(
  id: 'sale-$tripId',
  nature: TransactionNature.consumption,
  direction: Direction.debit,
  amount: 100,
  status: status,
  info: SaleInfo(
    type: SaleInfoType.trip,
    trip: Trip(id: tripId),
  ),
);

void main() {
  setUpAll(() => initializeDateFormatting('fr'));

  late FakeAccountApi api;

  setUp(() => api = FakeAccountApi());

  testWidgets('signed out, the tab asks to sign in and reads nothing', (tester) async {
    await pumpRoutes(
      tester,
      location: '/activity',
      routes: activityRoutes,
      overrides: activityOverrides(api: api, signedIn: false),
    );
    expect(find.byType(SignInRequired), findsOneWidget);
    expect(api.tripPageCalls, isEmpty);
  });

  testWidgets('what is due, then the trips with their cost and state', (tester) async {
    final start = DateTime(2026, 3, 2, 8, 10);
    api
      ..tripPages = {
        0: [
          _trip('t1', start, minutes: 16),
          _trip(
            't2',
            start.subtract(const Duration(hours: 2)),
            minutes: 9,
            bike: TripBikeType.mechanical,
          ),
        ],
      }
      ..tripSales = [_sale('t1', PaymentStatus.toInvoice), _sale('t2', PaymentStatus.paid)]
      ..balanceValue = const Balance(due: 400)
      ..paymentValue = const PaymentMethodInfo(isValid: true, maskedCardNumber: '************7061');
    await pumpRoutes(
      tester,
      location: '/activity',
      routes: activityRoutes,
      overrides: activityOverrides(api: api),
    );

    expect(find.text('À régler sur la prochaine facture'), findsOneWidget);
    expect(find.text(Fmt.money(400)), findsOneWidget);
    expect(find.textContaining('•••• 7061'), findsOneWidget);
    expect(find.text('16 min · électrique'), findsOneWidget);
    expect(find.text('9 min · mécanique'), findsOneWidget);
    expect(find.text('Saint-Sernin → Capitole'), findsNWidgets(2));
    expect(find.text('À régler'), findsOneWidget);
    expect(find.text('Payé'), findsOneWidget);
    // Two trips on one page of 50: the history ends there.
    await tester.scrollUntilVisible(find.textContaining("Début de l'historique"), 300);
    expect(api.tripPageCalls, [0]);
  });

  testWidgets('a trip opens its detail sheet', (tester) async {
    api.tripPages = {
      0: [_trip('t1', DateTime(2026, 3, 2, 8, 10), minutes: 16)],
    };
    await pumpRoutes(
      tester,
      location: '/activity',
      routes: activityRoutes,
      overrides: activityOverrides(api: api),
    );
    await tester.tap(find.text('16 min · électrique'));
    await tester.pumpAndSettle();
    expect(find.text('Départ'), findsOneWidget);
    expect(find.text('Arrivée'), findsOneWidget);
    expect(find.text('Saint-Sernin'), findsOneWidget);
    expect(find.text('Capitole'), findsOneWidget);
  });

  testWidgets('invoices: a bill is downloaded once and handed to the share sheet', (tester) async {
    api.transactionList = [
      Transaction(
        id: 'tx-1',
        nature: TransactionNature.subscription,
        status: PaymentStatus.paid,
        amount: 100,
        offerId: ticketOfferId,
        createdAt: DateTime.utc(2026, 3, 2, 9),
      ),
    ];
    final shared = SharedDocs();
    await pumpRoutes(
      tester,
      location: '/activity',
      routes: activityRoutes,
      overrides: activityOverrides(api: api),
      shared: shared,
    );
    await tester.tap(find.text('Factures'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Achat · Liberté 1 trajet'), findsOneWidget);
    await tester.tap(find.text('Achat · Liberté 1 trajet'));
    await tester.pump();
    await tester.pump();
    expect(api.billCalls, 1);
    expect(shared.names, ['facture-2026-03-02.pdf']);
  });

  testWidgets('statistics: operator figures, and no CO2 or calories', (tester) async {
    StatsSeries series(StatsType t, num total) =>
        StatsSeries(type: t, rawType: t.api, total: total);
    api.statsList = [
      series(StatsType.tripsCounts, 16),
      series(StatsType.tripsCountsMechanical, 11),
      series(StatsType.tripsCountsElectric, 5),
      series(StatsType.tripsDurations, 160),
    ];
    await pumpRoutes(
      tester,
      location: '/activity/stats',
      routes: activityRoutes,
      overrides: activityOverrides(api: api),
    );
    expect(find.text('16 trajets'), findsOneWidget);
    expect(find.text('11 mécaniques'), findsOneWidget);
    expect(find.text('5 électriques'), findsOneWidget);
    expect(find.text('Temps moyen'), findsOneWidget);
    expect(find.textContaining('CO2'), findsOneWidget, reason: 'only the source note names it');
    expect(find.textContaining('kcal'), findsNothing);
    expect(api.statsCalls, hasLength(1));
  });
}
