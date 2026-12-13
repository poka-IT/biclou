import 'package:biclou/core/error/failure.dart';
import 'package:biclou/core/kv_store.dart';
import 'package:biclou/core/pref_keys.dart';
import 'package:biclou/data/account/models/content.dart';
import 'package:biclou/data/contract/contract.dart';
import 'package:biclou/domain/stations_view.dart';
import 'package:biclou/features/news/routes.dart';
import 'package:biclou/l10n/generated/app_localizations.dart';
import 'package:biclou/state/city.dart';
import 'package:biclou/state/services.dart';
import 'package:biclou/state/stations.dart';
import 'package:biclou/ui/theme/theme.dart';
import 'package:clock/clock.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../state/news_fakes.dart';
import '../../support/builders.dart';
import '../../support/fakes.dart';

const _contract = 'toulouse';

Contract _toulouse({required bool news}) => Contract(
  id: 10001,
  name: _contract,
  commercialName: 'vélôToulouse',
  url: 'https://velotoulouse.tisseo.fr/',
  currency: 'EUR',
  timezone: 'Europe/Paris',
  languages: const ['fr'],
  center: const LatLng(43.6045, 1.444),
  inMaintenance: false,
  features: {if (news) 'news.activated.onmobile': 'true'},
);

void main() {
  setUpAll(() => initializeDateFormatting('fr'));

  final now = clock.now().toUtc();
  const day = Duration(days: 1);

  final events = [
    ContractEvent(
      id: 'old',
      type: EventType.closing,
      nature: EventNature.deterioration,
      startDate: now.subtract(day * 3),
      stations: const [EventStation(code: '45', label: '45 - PLACE DE LA DAURADE')],
    ),
    ContractEvent(
      id: 'urgent',
      type: EventType.closing,
      nature: EventNature.works,
      startDate: now.subtract(day),
      endDate: now.add(day * 2),
      highPriority: true,
      stations: const [EventStation(code: '7')],
      contents: const [
        EventContent(
          language: 'fr',
          title: 'Travaux de voirie',
          description: '<p>Fermée pendant les <b>travaux</b>.</p>',
        ),
      ],
    ),
    ContractEvent(
      id: 'next',
      type: EventType.closing,
      nature: EventNature.works,
      startDate: now.add(day * 5),
    ),
  ];

  late FakeContentApi api;

  setUp(() => api = FakeContentApi(eventList: events));

  Future<void> pumpNews(WidgetTester tester, {required bool news}) async {
    addTearDown(() => tester.pump(const Duration(seconds: 2)));
    final router = GoRouter(initialLocation: '/news', routes: newsRoutes);
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...testOverrides(prefs: MemoryKeyValueStore({PrefKeys.city: _contract})),
          currentContractProvider.overrideWithValue(_toulouse(news: news)),
          contractContentApiProvider(_contract).overrideWithValue(api),
          stationsProvider(_contract).overrideWithValue(
            StationsView(stations: [station(7)], dataAt: now, fromCache: false, liveOk: true),
          ),
        ],
        retry: (_, _) => null,
        child: MaterialApp.router(
          routerConfig: router,
          theme: buildTheme(),
          locale: const Locale('fr'),
          supportedLocales: L10n.supportedLocales,
          localizationsDelegates: const [
            L10n.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  testWidgets(
    'closings in force first, urgent on top, with station names; then the announced ones',
    (tester) async {
      await pumpNews(tester, news: false);
      expect(find.text('FERMETURES EN COURS'), findsOneWidget);
      expect(find.text('Travaux de voirie'), findsOneWidget);
      expect(find.text('Important'), findsOneWidget);
      expect(find.text('Station : Station 7'), findsOneWidget);
      expect(find.text('Fermée pendant les travaux.'), findsOneWidget);
      expect(find.text('Station dégradée'), findsOneWidget);
      expect(find.text('Station : Place de la Daurade'), findsOneWidget);
      expect(find.textContaining('sans date de fin'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Travaux de voirie')).dy,
        lessThan(tester.getTopLeft(find.text('Station dégradée')).dy),
      );
      expect(find.text('FERMETURES ANNONCÉES'), findsOneWidget);
      expect(find.textContaining('À partir du'), findsOneWidget);
    },
  );

  testWidgets('the news feed shows only where the contract publishes it', (tester) async {
    api.newsList = [
      const NewsItem(
        id: '1',
        title: 'Nouvelles stations',
        description: 'Trois stations <i>ouvrent</i>.',
      ),
    ];
    await pumpNews(tester, news: false);
    expect(find.text('NOUVELLES DU SERVICE'), findsNothing);
    expect(api.newsCalls, 0);
  });

  testWidgets('the news feed, when published', (tester) async {
    api.newsList = [
      const NewsItem(
        id: '1',
        title: 'Nouvelles stations',
        description: 'Trois stations <i>ouvrent</i>.',
      ),
    ];
    await pumpNews(tester, news: true);
    await tester.scrollUntilVisible(find.text('Nouvelles stations'), 200);
    expect(find.text('NOUVELLES DU SERVICE'), findsOneWidget);
    expect(find.text('Trois stations ouvrent.'), findsOneWidget);
  });

  testWidgets('a failure shows its reference', (tester) async {
    api.failure = AppFailure(FailureKind.serviceDown, ref: 'XYZ789');
    await pumpNews(tester, news: false);
    expect(find.text('vélôToulouse ne répond pas'), findsOneWidget);
    expect(find.text('Réf. XYZ789'), findsOneWidget);
  });

  testWidgets('nothing announced says so', (tester) async {
    api.eventList = const [];
    await pumpNews(tester, news: false);
    expect(find.text('Aucune fermeture de station annoncée.'), findsOneWidget);
  });
}
