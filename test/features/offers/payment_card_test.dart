import 'package:biclou/data/account/models/payment.dart';
import 'package:biclou/features/offers/offer_widgets.dart';
import 'package:biclou/l10n/generated/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUpAll(() => initializeDateFormatting('fr'));

  Future<void> pump(WidgetTester tester, PaymentMethodInfo? info) => tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: L10n.localizationsDelegates,
      supportedLocales: L10n.supportedLocales,
      home: Scaffold(
        body: PaymentCard(info: info, busy: false, onChange: () {}),
      ),
    ),
  );

  testWidgets('a valid card: its last digits and a way to change it', (tester) async {
    await pump(
      tester,
      const PaymentMethodInfo(isValid: true, maskedCardNumber: '************7061'),
    );
    expect(find.text('•••• 7061'), findsOneWidget);
    expect(find.text('Modifier'), findsOneWidget);
  });

  testWidgets('a valid method without card number (SEPA): registered', (tester) async {
    await pump(tester, const PaymentMethodInfo(id: 'p-1', isValid: true));
    expect(find.text('Moyen de paiement enregistré'), findsOneWidget);
    expect(find.text('Modifier'), findsOneWidget);
  });

  testWidgets('nothing yet: says so and offers to add a card', (tester) async {
    await pump(tester, const PaymentMethodInfo(id: 'p-1'));
    expect(find.text('Aucune carte enregistrée'), findsOneWidget);
    expect(find.text('Ajouter une carte'), findsOneWidget);
  });

  testWidgets('an expired card: not valid', (tester) async {
    await pump(tester, const PaymentMethodInfo(maskedCardNumber: '************7061'));
    expect(find.text('Carte non valide'), findsOneWidget);
  });
}
