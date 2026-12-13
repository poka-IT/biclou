import 'package:biclou/core/error/failure.dart';
import 'package:biclou/core/log/log.dart';
import 'package:biclou/data/account/models/account.dart';
import 'package:biclou/data/account/models/content.dart';
import 'package:biclou/data/account/models/payment.dart';
import 'package:biclou/data/account/models/rewards.dart';
import 'package:biclou/data/account/models/support.dart';
import 'package:biclou/data/api/api_client.dart';
import 'package:biclou/domain/stations_view.dart';
import 'package:biclou/features/account/bookmark_toggle.dart';
import 'package:biclou/features/account/log_share.dart';
import 'package:biclou/features/login/login_screen.dart';
import 'package:biclou/state/city.dart';
import 'package:biclou/state/session.dart';
import 'package:biclou/state/stations.dart';
import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/builders.dart';
import '../../support/fakes.dart';
import 'fakes.dart';
import 'harness.dart';

const _friendTicket = RewardsConfiguration([
  RewardRule(
    name: RewardRuleName.promocode,
    rawName: 'PROMOCODE',
    type: RewardRuleType.valuation,
    enabled: true,
    reward: 50,
  ),
]);

void main() {
  setUpAll(() => initializeDateFormatting('fr'));

  late FakeAccountApi api;
  late FakeContentApi content;

  setUp(() {
    api = FakeAccountApi();
    content = FakeContentApi();
  });

  /// Scrolls until [finder] is built, then wholly on screen.
  Future<void> scrollTo(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(finder, 200, scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
  }

  group('home', () {
    testWidgets('signed in: identity, points and the menu', (tester) async {
      await pumpAccount(
        tester,
        location: '/account',
        overrides: signedIn(api: api, content: content),
      );
      await tester.pumpAndSettle();

      expect(find.text('AM'), findsOneWidget);
      expect(find.text('Ana Martin'), findsOneWidget);
      expect(find.text('20'), findsOneWidget);

      await tester.tap(find.text('20'));
      await tester.pumpAndSettle();
      expect(find.text('Points et parrainage'), findsWidgets);
    });

    testWidgets('one way to the preferences: the menu row', (tester) async {
      await pumpAccount(
        tester,
        location: '/account',
        overrides: signedIn(api: api, content: content),
      );
      await tester.pumpAndSettle();
      expect(find.byTooltip('Préférences'), findsNothing);
      await scrollTo(tester, find.text('Préférences'));
      expect(find.text('Préférences'), findsOneWidget);
    });

    testWidgets('the card on file, and a way to the offers to change it', (tester) async {
      api.card = const PaymentMethodInfo(isValid: true, maskedCardNumber: '************7061');
      await pumpAccount(
        tester,
        location: '/account',
        overrides: signedIn(api: api, content: content),
      );
      await tester.pumpAndSettle();
      await scrollTo(tester, find.text('Moyen de paiement'));
      expect(find.text('•••• 7061'), findsOneWidget);
      await tester.tap(find.text('Moyen de paiement'));
      await tester.pumpAndSettle();
      expect(find.text('route /offers'), findsOneWidget);
    });

    testWidgets('a valid method without card number (SEPA): registered', (tester) async {
      api.card = const PaymentMethodInfo(id: 'p-1', isValid: true);
      await pumpAccount(
        tester,
        location: '/account',
        overrides: signedIn(api: api, content: content),
      );
      await tester.pumpAndSettle();
      await scrollTo(tester, find.text('Moyen de paiement'));
      expect(find.text('Enregistré'), findsOneWidget);
      expect(find.text('À ajouter'), findsNothing);
    });

    testWidgets('no card yet: says so', (tester) async {
      api.card = const PaymentMethodInfo(id: 'p-1');
      await pumpAccount(
        tester,
        location: '/account',
        overrides: signedIn(api: api, content: content),
      );
      await tester.pumpAndSettle();
      await scrollTo(tester, find.text('Moyen de paiement'));
      expect(find.text('À ajouter'), findsOneWidget);
    });

    testWidgets('the statistics are one tap away', (tester) async {
      await pumpAccount(
        tester,
        location: '/account',
        overrides: signedIn(api: api, content: content),
        extra: [GoRoute(path: '/activity/stats', builder: (_, _) => const RouteProbe('/stats'))],
      );
      await tester.pumpAndSettle();
      await scrollTo(tester, find.text('Statistiques'));
      await tester.tap(find.text('Statistiques'));
      await tester.pumpAndSettle();
      expect(find.text('route /stats'), findsOneWidget);
    });

    testWidgets('signed out: a sign-in prompt, no account call', (tester) async {
      await pumpAccount(
        tester,
        location: '/account',
        overrides: accountOverrides(
          api: api,
          content: content,
          session: FakeSessionController(const SignedOut()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Connexion nécessaire'), findsOneWidget);
      expect(api.calls, isEmpty);
    });

    testWidgets('one city signed in: no other cities', (tester) async {
      await pumpAccount(
        tester,
        location: '/account',
        overrides: [
          ...signedIn(api: api, content: content),
          citySessionsProvider.overrideWith(
            () => FakeCitySessions(signedInCities({'toulouse': 'acc-1'})),
          ),
        ],
      );
      await tester.pumpAndSettle();
      expect(find.text('AUTRES VILLES CONNECTÉES'), findsNothing);
    });

    testWidgets('the other signed-in cities, one tap to show one with its account', (tester) async {
      final cookies = FakeWebLoginCookies();
      await pumpAccount(
        tester,
        location: '/account',
        overrides: [
          ...accountOverrides(api: api, content: content, cookies: cookies),
          citySessionsProvider.overrideWith(
            () => FakeCitySessions(signedInCities({'toulouse': 'acc-1', 'lyon': 'acc-2'})),
          ),
        ],
      );
      await tester.pumpAndSettle();
      await scrollTo(tester, find.byKey(const Key('account.city.lyon')));
      expect(find.text('AUTRES VILLES CONNECTÉES'), findsOneWidget);
      expect(find.byKey(const Key('account.city.toulouse')), findsNothing, reason: 'on screen');

      await tester.tap(find.byKey(const Key('account.city.lyon')));
      await tester.pumpAndSettle();

      final container = ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));
      expect(container.read(cityChoiceProvider), 'lyon');
      expect(cookies.clears, 1, reason: 'a web login started in Toulouse stays there');
      await scrollTo(tester, find.byKey(const Key('account.city.toulouse')));
      expect(find.byKey(const Key('account.city.lyon')), findsNothing);
    });
  });

  testWidgets('profile edit sends only the changed field', (tester) async {
    await pumpAccount(
      tester,
      location: '/account/profile/edit',
      overrides: signedIn(api: api, content: content),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextField, 'Prénom'), 'Anna');
    await scrollTo(tester, find.byKey(const Key('profile.save')));
    await tester.tap(find.byKey(const Key('profile.save')));
    await tester.pumpAndSettle();

    expect(api.patches.single.toJson(), {'firstName': 'Anna'});
    expect(find.text('Profil enregistré'), findsOneWidget);
  });

  group('rewards', () {
    testWidgets('the auto-spend switch writes the new choice', (tester) async {
      content.config = const RewardsConfiguration([
        RewardRule(
          name: RewardRuleName.currency,
          rawName: 'CURRENCY',
          type: RewardRuleType.valuation,
          enabled: true,
          reward: 5,
        ),
      ]);
      await pumpAccount(
        tester,
        location: '/account/rewards',
        overrides: signedIn(api: api, content: content),
      );
      await tester.pumpAndSettle();

      await scrollTo(tester, find.byKey(const Key('rewards.autoSpend')));
      await tester.tap(find.byKey(const Key('rewards.autoSpend')));
      await tester.pumpAndSettle();

      expect(api.calls, contains('autoSpend true'));
      expect(tester.widget<Switch>(find.byKey(const Key('rewards.autoSpend'))).value, isTrue);
    });

    testWidgets(
      'inviting a friend spends the points once, after confirmation, and puts a ticket here',
      (tester) async {
        api.points = const RewardsBalance(balance: 80);
        content.config = _friendTicket;
        await pumpAccount(
          tester,
          location: '/account/rewards',
          overrides: signedIn(api: api, content: content),
        );
        await tester.pumpAndSettle();

        await scrollTo(tester, find.byKey(const Key('rewards.invite')));
        await tester.tap(find.byKey(const Key('rewards.invite')));
        await tester.pumpAndSettle();
        expect(api.calls, isNot(contains('promocode')));

        await tester.tap(find.text('Obtenir le ticket'));
        await tester.pumpAndSettle();

        expect(api.calls.where((c) => c == 'promocode'), hasLength(1));
        // The code goes straight into a ticket on this account (§6.7).
        expect(api.processes.single.parameters, containsPair('promocode', 'AMI-4242'));
        expect('${api.processes.single.parameters['offerId']}', endsWith('579060'));
        expect(
          find.text('Ticket ajouté à votre compte. Libérez le vélo de votre ami à la station.'),
          findsOneWidget,
        );
      },
    );

    testWidgets('the invite button stays off below the price', (tester) async {
      api.points = const RewardsBalance(balance: 20);
      content.config = _friendTicket;
      await pumpAccount(
        tester,
        location: '/account/rewards',
        overrides: signedIn(api: api, content: content),
      );
      await tester.pumpAndSettle();

      await scrollTo(tester, find.byKey(const Key('rewards.invite')));
      expect(
        tester.widget<ButtonStyleButton>(find.byKey(const Key('rewards.invite'))).onPressed,
        isNull,
      );
      expect(find.text('Il vous manque 30 points.'), findsOneWidget);
    });
  });

  group('bookmarks', () {
    final station42 = GoRoute(
      path: '/station',
      builder: (_, _) => const Scaffold(body: Center(child: BookmarkToggle(station: 42))),
    );

    testWidgets('the toggle sends a signed-out user to the login', (tester) async {
      await pumpAccount(
        tester,
        location: '/station',
        extra: [station42],
        overrides: accountOverrides(
          api: api,
          content: content,
          session: FakeSessionController(const SignedOut()),
        ),
      );
      await tester.tap(find.byKey(const Key('bookmark.42')));
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(api.calls, isEmpty);
    });

    testWidgets('the toggle adds then removes, with its label following', (tester) async {
      await pumpAccount(
        tester,
        location: '/station',
        extra: [station42],
        overrides: signedIn(api: api, content: content),
      );
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Ajouter aux favoris'), findsOneWidget);

      api.profile = const Account(
        id: 'acc-1',
        firstName: 'Ana',
        lastName: 'Martin',
        stationBookmarks: [42],
      );
      await tester.tap(find.byKey(const Key('bookmark.42')));
      await tester.pumpAndSettle();
      expect(api.calls, contains('bookmark.add 42'));
      expect(find.bySemanticsLabel('Retirer des favoris'), findsOneWidget);

      await tester.tap(find.byKey(const Key('bookmark.42')));
      await tester.pumpAndSettle();
      expect(api.calls, contains('bookmark.remove 42'));
    });

    testWidgets('the list names the stations and removes one', (tester) async {
      api.profile = const Account(id: 'acc-1', stationBookmarks: [7]);
      await pumpAccount(
        tester,
        location: '/account/bookmarks',
        overrides: [
          ...signedIn(api: api, content: content),
          stationsProvider('toulouse').overrideWithValue(
            StationsView(
              stations: [station(7)],
              dataAt: clock.now(),
              fromCache: false,
              liveOk: true,
            ),
          ),
        ],
      );
      await tester.pumpAndSettle();

      expect(find.text('Station 7'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel(RegExp('Retirer .*des favoris')));
      await tester.pumpAndSettle();
      expect(api.calls, contains('bookmark.remove 7'));
    });

    testWidgets('a bookmark opens its station on the map', (tester) async {
      api.profile = const Account(id: 'acc-1', stationBookmarks: [7]);
      final router = await pumpAccount(
        tester,
        location: '/account/bookmarks',
        overrides: [
          ...signedIn(api: api, content: content),
          stationsProvider('toulouse').overrideWithValue(
            StationsView(
              stations: [station(7)],
              dataAt: clock.now(),
              fromCache: false,
              liveOk: true,
            ),
          ),
        ],
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Station 7'));
      await tester.pumpAndSettle();
      expect(router.routerDelegate.currentConfiguration.uri.toString(), '/map?station=7');
    });
  });

  group('help', () {
    testWidgets('a topic lists its questions; an answer unfolds', (tester) async {
      content.faqsByTopic = {
        FaqTopic.ride: const [
          Faq(
            id: 'f1',
            rank: 1,
            contents: [
              FaqEntry(
                question: 'Comment rendre un vélo ?',
                response: 'Poussez-le dans un point libre.',
                language: 'fr',
              ),
            ],
          ),
        ],
      };
      await pumpAccount(
        tester,
        location: '/account/help',
        overrides: signedIn(api: api, content: content),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Un trajet'));
      await tester.pumpAndSettle();
      expect(find.text('Comment rendre un vélo ?'), findsOneWidget);
      expect(find.text('Poussez-le dans un point libre.'), findsNothing);

      await tester.tap(find.text('Comment rendre un vélo ?'));
      await tester.pumpAndSettle();
      expect(find.text('Poussez-le dans un point libre.'), findsOneWidget);
    });

    testWidgets('the search looks across topics', (tester) async {
      content.faqsByTopic = {
        FaqTopic.payment: const [
          Faq(
            id: 'p1',
            contents: [
              FaqEntry(
                question: 'Quels moyens de paiement ?',
                response: 'Carte bancaire.',
                language: 'fr',
              ),
            ],
          ),
        ],
        FaqTopic.ride: const [
          Faq(
            id: 'r1',
            contents: [
              FaqEntry(question: 'Où rendre le vélo ?', response: 'En station.', language: 'fr'),
            ],
          ),
        ],
      };
      await pumpAccount(
        tester,
        location: '/account/help',
        overrides: signedIn(api: api, content: content),
      );
      await tester.enterText(find.byType(TextField), 'carte');
      await tester.pumpAndSettle();

      expect(find.text('Quels moyens de paiement ?'), findsOneWidget);
      expect(find.text('Où rendre le vélo ?'), findsNothing);
    });

    testWidgets("Biclou's privacy policy and site, signed in or not", (tester) async {
      await pumpAccount(
        tester,
        location: '/account/help',
        overrides: accountOverrides(session: FakeSessionController(const SignedOut())),
      );
      await tester.pumpAndSettle();
      await scrollTo(tester, find.byKey(const Key('help.site')));

      expect(find.text('Confidentialité'), findsOneWidget);
      expect(find.text('Site de Biclou'), findsOneWidget);
      expect(find.byKey(const Key('help.privacy')), findsOneWidget);
    });

    testWidgets('the contact form checks the message, then sends it once', (tester) async {
      await pumpAccount(
        tester,
        location: '/account/help/contact',
        overrides: signedIn(api: api, content: content),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('contact.send')));
      await tester.pump();
      expect(find.text('Écrivez votre message.'), findsOneWidget);
      expect(api.messages, isEmpty);

      await tester.tap(find.byKey(const Key('contact.type.PAYMENT')));
      await tester.enterText(
        find.byKey(const Key('contact.message')),
        'Prélevé deux fois le 3 mars.',
      );
      await tester.tap(find.byKey(const Key('contact.send')));
      await tester.pumpAndSettle();

      expect(api.messages.single.complaintType, ComplaintType.payment);
      expect(api.messages.single.message, 'Prélevé deux fois le 3 mars.');
      expect(find.text('Message envoyé'), findsOneWidget);
    });

    testWidgets('an uncertain send is not offered again', (tester) async {
      api.supportResult = WriteFailed(
        AppFailure(FailureKind.timeout, operation: 'support.mail'),
        certain: false,
      );
      await pumpAccount(
        tester,
        location: '/account/help/contact',
        overrides: signedIn(api: api, content: content),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('contact.message')),
        'Le vélo 1234 a un pneu crevé.',
      );
      await tester.tap(find.byKey(const Key('contact.send')));
      await tester.pumpAndSettle();

      expect(find.textContaining("L'envoi n'est pas confirmé"), findsOneWidget);
      expect(find.byKey(const Key('contact.send')), findsNothing);
      expect(api.messages, hasLength(1));
    });
  });

  testWidgets('settings: sign out asks first, then forgets the web login', (tester) async {
    final session = FakeSessionController();
    final cookies = FakeWebLoginCookies();
    await pumpAccount(
      tester,
      location: '/account/settings',
      overrides: accountOverrides(api: api, content: content, session: session, cookies: cookies),
    );
    await tester.pumpAndSettle();

    await scrollTo(tester, find.text('Se déconnecter'));
    expect(find.byKey(const Key('settings.signOutAll')), findsNothing, reason: 'one city only');
    await tester.tap(find.text('Se déconnecter'));
    await tester.pumpAndSettle();
    expect(find.text('Se déconnecter ?'), findsOneWidget);
    expect(session.signOuts, 0);

    await tester.tap(find.widgetWithText(FilledButton, 'Se déconnecter'));
    await tester.pumpAndSettle();
    expect(session.signOuts, 1);
    expect(cookies.clears, 1);
  });

  testWidgets('settings: several cities, sign out of all of them at once', (tester) async {
    final session = FakeSessionController();
    final cities = FakeCitySessions(signedInCities({'toulouse': 'acc-1', 'lyon': 'acc-2'}));
    final cookies = FakeWebLoginCookies();
    await pumpAccount(
      tester,
      location: '/account/settings',
      overrides: [
        ...accountOverrides(api: api, content: content, session: session, cookies: cookies),
        citySessionsProvider.overrideWith(() => cities),
      ],
    );
    await tester.pumpAndSettle();

    await scrollTo(tester, find.byKey(const Key('settings.signOutAll')));
    expect(find.text('Se déconnecter de toutes les villes'), findsOneWidget);
    await tester.tap(find.byKey(const Key('settings.signOutAll')));
    await tester.pumpAndSettle();
    expect(find.textContaining('la session de chaque ville'), findsOneWidget);
    expect(cities.signOutAlls, 0);

    await tester.tap(find.widgetWithText(FilledButton, 'Se déconnecter'));
    await tester.pumpAndSettle();
    expect(cities.signOutAlls, 1);
    expect(session.signOuts, 0, reason: 'one call ends them all');
    expect(cookies.clears, 1);
    expect(find.text('Vous êtes déconnecté de toutes les villes.'), findsOneWidget);
  });

  group('diagnostics', () {
    testWidgets('lists the log, finds a line by reference and shares a header without account id', (
      tester,
    ) async {
      final failure = AppFailure(FailureKind.serviceDown, operation: 'diag.test');
      log.failure('diagtest', failure, 'diag test failure');
      log.i('diagtest', 'diag test line');

      Map<String, Object?>? shared;
      await pumpAccount(
        tester,
        location: '/account/diagnostics',
        overrides: [
          ...signedIn(api: api, content: content),
          logSharerProvider.overrideWithValue((header, subject) async => shared = header),
        ],
      );
      await tester.pumpAndSettle();
      expect(find.text('Connecté (toulouse)'), findsOneWidget);

      await scrollTo(tester, find.byKey(const Key('diag.search')));
      await tester.enterText(find.byKey(const Key('diag.search')), failure.ref);
      await tester.pumpAndSettle();
      expect(find.text('diag test failure'), findsOneWidget);
      expect(find.text('diag test line'), findsNothing);

      await scrollTo(tester, find.byKey(const Key('diag.share')));
      await tester.tap(find.byKey(const Key('diag.share')));
      await tester.pumpAndSettle();
      expect(shared, isNotNull);
      expect(shared!['signedIn'], isTrue);
      expect(shared!['city'], 'toulouse');
      expect(shared!['logSession'], log.session);
      expect(shared!.values.whereType<String>(), isNot(contains('acc-1')));
    });
  });
}
