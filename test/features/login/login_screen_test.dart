import 'package:biclou/core/pref_keys.dart';
import 'package:biclou/data/auth/identity_store.dart';
import 'package:biclou/data/auth/keycloak_client.dart';
import 'package:biclou/features/account/account_screen.dart';
import 'package:biclou/features/login/login_screen.dart';
import 'package:biclou/features/login/web_login_screen.dart';
import 'package:biclou/state/services.dart';
import 'package:biclou/state/session.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fakes.dart';
import '../account/fakes.dart';
import '../account/harness.dart';

void main() {
  setUpAll(() => initializeDateFormatting('fr'));

  late FakeSessionController session;

  setUp(() => session = FakeSessionController(const SignedOut()));

  Future<void> fill(WidgetTester tester, {String? email, String code = '123456'}) async {
    if (email != null) await tester.enterText(find.byKey(const Key('login.email')), email);
    await tester.enterText(find.byKey(const Key('login.code')), code);
    await tester.tap(find.byKey(const Key('login.submit')));
    await tester.pump();
    await tester.pump();
  }

  testWidgets('prefills the last e-mail; bad input shows errors and sends nothing', (tester) async {
    await pumpAccount(
      tester,
      location: '/login',
      overrides: accountOverrides(session: session),
      prefs: {PrefKeys.lastEmail: 'ana@example.org'},
    );
    expect(find.text('ana@example.org'), findsOneWidget);

    await fill(tester, email: 'ana@', code: '12');
    expect(find.text("Cette adresse e-mail n'est pas valide."), findsOneWidget);
    expect(find.text('Le code secret compte 6 chiffres.'), findsOneWidget);
    expect(session.codeLogins, isEmpty);
  });

  testWidgets('a good code signs in and leaves the login', (tester) async {
    final router = await pumpAccount(
      tester,
      location: '/account',
      overrides: accountOverrides(session: session),
    );
    final result = router.push<bool>('/login');
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);

    await fill(tester, email: ' ana@example.org ', code: '123456');
    await tester.pumpAndSettle();

    expect(session.codeLogins.single, (email: 'ana@example.org', code: '123456'));
    expect(find.byType(LoginScreen), findsNothing);
    expect(find.byType(AccountScreen), findsOneWidget);
    expect(await result, isTrue);
  });

  for (final (reason, text) in [
    (LoginRefusal.badCredentials, 'Adresse ou code incorrect'),
    (LoginRefusal.otherDevice, 'Compte ouvert sur un autre appareil'),
    (LoginRefusal.locked, 'Compte bloqué'),
  ]) {
    testWidgets('a ${reason.name} refusal explains itself', (tester) async {
      session.signInError = LoginRefused(reason, 'Message de Keycloak');
      await pumpAccount(
        tester,
        location: '/login',
        overrides: accountOverrides(session: session),
      );
      await fill(tester, email: 'ana@example.org');

      expect(find.byKey(Key('login.refusal.${reason.name}')), findsOneWidget);
      expect(find.text(text), findsOneWidget);
      expect(find.byType(LoginScreen), findsOneWidget);
      if (reason == LoginRefusal.otherDevice) {
        await tester.scrollUntilVisible(
          find.text('Déconnecter tous les appareils'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Déconnecter tous les appareils'), findsOneWidget);
      }
    });
  }

  testWidgets('needsBrowser opens the web login, which says when it cannot show', (tester) async {
    session.signInError = const LoginRefused(LoginRefusal.needsBrowser);
    await pumpAccount(
      tester,
      location: '/login',
      overrides: accountOverrides(session: session),
    );
    await fill(tester, email: 'ana@example.org');
    await tester.pumpAndSettle();

    expect(find.byType(WebLoginScreen), findsOneWidget);
    expect(
      find.text("La page de connexion ne peut pas s'afficher sur cet appareil."),
      findsOneWidget,
    );
  });

  testWidgets('a city without accounts is explained, with no form', (tester) async {
    await pumpAccount(
      tester,
      location: '/login',
      contract: testContract(name: 'mulhouse', commercialName: 'VéloCité', accounts: false),
      overrides: accountOverrides(session: session),
    );
    expect(find.byKey(const Key('login.email')), findsNothing);
    expect(find.textContaining('ne propose pas de compte'), findsOneWidget);

    await tester.tap(find.text('Changer de ville'));
    await tester.pumpAndSettle();
    expect(find.text('route /city'), findsOneWidget);
  });

  for (final (end, text) in [
    (SessionEnd.credentialsChanged, "Le code enregistré n'est plus accepté"),
    (SessionEnd.refused, 'Votre session a pris fin'),
    (SessionEnd.otherDevice, 'Compte ouvert sur un autre appareil'),
  ]) {
    testWidgets('says why the last session ended: ${end.name}', (tester) async {
      await pumpAccount(
        tester,
        location: '/login',
        overrides: [
          ...accountOverrides(session: session),
          identityStoreProvider.overrideWithValue(_Ended(end)),
        ],
      );
      expect(find.textContaining(text), findsOneWidget);
    });
  }

  testWidgets('a sign-out of the user shows no message', (tester) async {
    await pumpAccount(
      tester,
      location: '/login',
      overrides: [
        ...accountOverrides(session: session),
        identityStoreProvider.overrideWithValue(_Ended(SessionEnd.signedOut)),
      ],
    );
    expect(find.textContaining('session a pris fin'), findsNothing);
  });
}

/// An identity store whose previous session ended for [end].
final class _Ended extends IdentityStore {
  _Ended(this.end)
    : super(
        keycloak: KeycloakClient(userAgent: 'test'),
        secrets: MemorySecretStore(),
      );

  final SessionEnd end;

  @override
  SessionEnd? lastEnd(String contract) => contract == 'toulouse' ? end : null;
}
