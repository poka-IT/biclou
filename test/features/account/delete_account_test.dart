import 'package:biclou/core/error/failure.dart';
import 'package:biclou/data/account/account_deletion.dart';
import 'package:biclou/features/account/delete_account_screen.dart';
import 'package:biclou/features/login/sign_out.dart';
import 'package:biclou/state/account_deletion.dart';
import 'package:biclou/state/session.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_account_deletion.dart';
import '../../support/fakes.dart';
import 'fakes.dart';
import 'harness.dart';

/// "Supprimer mon compte", from Préférences, with the real session
/// controller over two signed-in cities and a fake deletion service.
void main() {
  setUpAll(() => initializeDateFormatting('fr'));

  late FakeAccountDeletion service;
  late FakeCitySessions cities;
  late FakeWebLoginCookies cookies;

  setUp(() {
    service = FakeAccountDeletion();
    cities = FakeCitySessions(signedInCities({'toulouse': 'acc-1', 'lyon': 'acc-2'}));
    cookies = FakeWebLoginCookies();
  });

  List<Override> overrides() => [
    citySessionsProvider.overrideWith(() => cities),
    webLoginCookiesProvider.overrideWithValue(cookies),
    accountDeletionServiceProvider.overrideWith((ref, _) => service),
  ];

  final withSupport = testContract(
    features: {'crc.mail.to': 'contact@example.org', 'crc.phone': '05 00 00 00 00'},
  );

  /// Opens the screen from Préférences.
  Future<void> open(WidgetTester tester) async {
    await pumpAccount(
      tester,
      location: '/account/settings',
      contract: withSupport,
      overrides: overrides(),
    );
    await tester.pumpAndSettle();
    final entry = find.byKey(const Key('settings.deleteAccount'));
    await tester.scrollUntilVisible(entry, 200, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: entry, matching: find.text('vélôToulouse')),
      findsOneWidget,
      reason: 'the entry names the city',
    );
    await tester.tap(entry);
    await tester.pumpAndSettle();
    expect(find.byType(DeleteAccountScreen), findsOneWidget);
  }

  /// Taps the red button, then confirms in the dialog.
  Future<void> sendConfirmed(WidgetTester tester) async {
    final send = find.byKey(const Key('deleteAccount.send'));
    await tester.ensureVisible(send);
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(find.text('Supprimer le compte vélôToulouse ?'), findsOneWidget);
    expect(service.sends, 0, reason: 'nothing leaves before the confirmation');
    await tester.tap(find.byKey(const Key('deleteAccount.confirm')));
    await tester.pumpAndSettle();
  }

  testWidgets('explains, asks, sends once and signs out of that city only', (tester) async {
    await open(tester);
    expect(find.text('Compte vélôToulouse'), findsOneWidget);
    expect(find.textContaining('La demande part chez vélôToulouse'), findsOneWidget);
    expect(find.textContaining('abonnements, tickets et points'), findsOneWidget);
    expect(find.textContaining('définitive'), findsOneWidget);
    expect(find.text('Supprimer mon compte vélôToulouse'), findsOneWidget);
    expect(find.byKey(const Key('deleteAccount.mail')), findsNothing, reason: 'no detour yet');

    await sendConfirmed(tester);

    expect(service.sends, 1);
    expect(find.text('Compte supprimé'), findsOneWidget);
    expect(cities.signOuts, ['toulouse']);
    expect(cities.state.byContract.keys, ['lyon']);
    expect(cookies.clears, 1);

    await tester.tap(find.byKey(const Key('deleteAccount.done')));
    await tester.pumpAndSettle();
    expect(find.byType(DeleteAccountScreen), findsNothing);
  });

  testWidgets('cancelling the dialog sends nothing', (tester) async {
    await open(tester);
    await tester.tap(find.byKey(const Key('deleteAccount.send')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();

    expect(service.sends, 0);
    expect(find.text('Supprimer mon compte vélôToulouse'), findsOneWidget);
  });

  testWidgets('a refusal says why, offers the customer service and a new request', (tester) async {
    service.sendOutcome = DeletionRefused(
      AppFailure(FailureKind.offline, operation: 'process.ACCOUNT_UNSUBSCRIBE'),
    );
    await open(tester);
    await sendConfirmed(tester);

    expect(find.text('Pas de connexion'), findsOneWidget);
    expect(cities.signOuts, isEmpty);
    expect(cookies.clears, 0);
    await tester.scrollUntilVisible(
      find.byKey(const Key('deleteAccount.site')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('service client de vélôToulouse'), findsOneWidget);
    expect(find.byKey(const Key('deleteAccount.mail')), findsOneWidget);
    expect(find.text('Site de vélôToulouse'), findsOneWidget);
    final send = tester.widget<ButtonStyleButton>(find.byKey(const Key('deleteAccount.send')));
    expect(send.onPressed, isNotNull);
  });

  testWidgets('an unknown answer is read back, never sent again', (tester) async {
    service
      ..sendOutcome = DeletionUnknown(AppFailure(FailureKind.timeout, operation: 'test'))
      ..checkOutcome = const AccountDeleted();
    await open(tester);
    await sendConfirmed(tester);

    expect(find.text('Suppression non confirmée'), findsOneWidget);
    expect(find.byKey(const Key('deleteAccount.send')), findsNothing);
    expect(cities.signOuts, isEmpty);

    await tester.tap(find.byKey(const Key('deleteAccount.check')));
    await tester.pumpAndSettle();

    expect(service.checks, 1);
    expect(service.sends, 1);
    expect(find.text('Compte supprimé'), findsOneWidget);
    expect(cities.signOuts, ['toulouse']);
  });
}
