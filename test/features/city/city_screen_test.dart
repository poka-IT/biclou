import 'package:biclou/app/app.dart';
import 'package:biclou/core/geo.dart';
import 'package:biclou/core/kv_store.dart';
import 'package:biclou/core/pref_keys.dart';
import 'package:biclou/features/city/city_screen.dart';
import 'package:biclou/features/login/sign_out.dart';
import 'package:biclou/l10n/generated/app_localizations.dart';
import 'package:biclou/state/session.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/builders.dart';
import '../../support/fakes.dart';
import '../account/fakes.dart';

/// First launch: "Utiliser ma position" picks the closest city.
void main() {
  setUpAll(() => initializeDateFormatting('fr'));

  const contracts = [
    {
      'id': 1,
      'name': 'toulouse',
      'commercialName': 'vélôToulouse',
      'geoPosition': {'latitude': '43.6045', 'longitude': '1.444'},
    },
    {
      'id': 2,
      'name': 'lyon',
      'commercialName': "Vélo'v",
      'geoPosition': {'latitude': '45.764', 'longitude': '4.8357'},
    },
  ];

  testWidgets('a fix that takes time still picks the closest city', (tester) async {
    final prefs = MemoryKeyValueStore();
    await tester.pumpWidget(
      ProviderScope(
        overrides: testOverrides(
          prefs: prefs,
          location: FakeLocationSource(
            fixes: [UserLocation(capitole, accuracy: 5, at: DateTime.utc(2026, 12, 12))],
            firstFixAfter: const Duration(seconds: 2),
          ),
          stationsApi: FakeStationsApi(contracts: contracts),
        ),
        retry: (_, _) => null,
        child: const BiclouApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Votre ville'), findsOneWidget);

    await tester.tap(find.text('Utiliser ma position'));
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(seconds: 1));

    expect(find.textContaining('Position introuvable'), findsNothing);
    expect(prefs.getString(PrefKeys.city), 'toulouse');
    expect(find.text('Votre ville'), findsNothing, reason: 'on to the map');
    await tester.pump(const Duration(seconds: 2));
  });

  group('another city', () {
    Future<(FakeSessionController, FakeWebLoginCookies, MemoryKeyValueStore)> pumpCities(
      WidgetTester tester,
      Session session, {
      SignedInCities? cities,
    }) async {
      final prefs = MemoryKeyValueStore({PrefKeys.city: 'toulouse'});
      final controller = FakeSessionController(session);
      final cookies = FakeWebLoginCookies();
      // Lets the journal flush its last lines (a one-second timer).
      addTearDown(() => tester.pump(const Duration(seconds: 2)));
      final router = GoRouter(
        initialLocation: '/city',
        routes: [
          GoRoute(path: '/city', builder: (_, _) => const CityScreen()),
          GoRoute(path: '/map', builder: (_, _) => const Text('route /map')),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...testOverrides(
              prefs: prefs,
              stationsApi: FakeStationsApi(contracts: contracts),
            ),
            sessionControllerProvider.overrideWith(() => controller),
            if (cities != null) citySessionsProvider.overrideWith(() => FakeCitySessions(cities)),
            webLoginCookiesProvider.overrideWithValue(cookies),
          ],
          retry: (_, _) => null,
          child: MaterialApp.router(
            routerConfig: router,
            localizationsDelegates: L10n.localizationsDelegates,
            supportedLocales: L10n.supportedLocales,
          ),
        ),
      );
      await tester.pumpAndSettle();
      return (controller, cookies, prefs);
    }

    testWidgets('signed in: switches with no question, keeps the session, forgets the web login', (
      tester,
    ) async {
      final (session, cookies, prefs) = await pumpCities(
        tester,
        const SignedIn(contract: 'toulouse', accountId: 'acc-1'),
      );
      await tester.tap(find.text("Vélo'v"));
      await tester.pumpAndSettle();
      expect(session.signOuts, 0);
      expect(cookies.clears, 1);
      expect(prefs.getString(PrefKeys.city), 'lyon');
      expect(find.text('route /map'), findsOneWidget);
    });

    testWidgets('signed out: no question, the web login cookies go too', (tester) async {
      final (session, cookies, prefs) = await pumpCities(tester, const SignedOut());
      await tester.tap(find.text("Vélo'v"));
      await tester.pumpAndSettle();
      expect(session.signOuts, 0);
      expect(cookies.clears, 1);
      expect(prefs.getString(PrefKeys.city), 'lyon');
    });

    testWidgets('marks the cities the user is signed in to', (tester) async {
      await pumpCities(
        tester,
        const SignedIn(contract: 'toulouse', accountId: 'acc-1'),
        cities: signedInCities({'toulouse': 'acc-1', 'lyon': 'acc-2'}),
      );
      expect(find.text('Toulouse · connecté'), findsOneWidget);
      expect(find.text('Lyon · connecté'), findsOneWidget);
    });

    testWidgets('the same city again keeps everything', (tester) async {
      final (session, cookies, _) = await pumpCities(
        tester,
        const SignedIn(contract: 'toulouse', accountId: 'acc-1'),
      );
      await tester.tap(find.text('vélôToulouse'));
      await tester.pumpAndSettle();
      expect(session.signOuts, 0);
      expect(cookies.clears, 0);
    });
  });
}
