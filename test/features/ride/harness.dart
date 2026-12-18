import 'package:biclou/core/geo.dart';
import 'package:biclou/core/kv_store.dart';
import 'package:biclou/core/pref_keys.dart';
import 'package:biclou/core/screen_wake.dart';
import 'package:biclou/data/account/models/defect.dart';
import 'package:biclou/data/account/models/offer.dart';
import 'package:biclou/data/account/models/rewards.dart';
import 'package:biclou/data/contract/contract.dart';
import 'package:biclou/data/stations/bike.dart';
import 'package:biclou/data/stations/station.dart';
import 'package:biclou/domain/stations_view.dart';
import 'package:biclou/features/ride/routes.dart';
import 'package:biclou/l10n/generated/app_localizations.dart';
import 'package:biclou/state/account.dart';
import 'package:biclou/state/city.dart';
import 'package:biclou/state/ride.dart';
import 'package:biclou/state/session.dart';
import 'package:biclou/state/stations.dart';
import 'package:biclou/ui/theme/theme.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../state/ride_support.dart';
import '../../support/fakes.dart';

/// A contract of the ride tests: accounts enabled, plus [features].
Contract rideContract({Map<String, String> features = const {}}) => Contract.fromJson({
  'id': 1,
  'name': 'toulouse',
  'commercialName': 'vélôToulouse',
  'features': [
    for (final e in {'keycloak.enabled': 'true', ...features}.entries)
      {
        'name': e.key,
        'active': true,
        'parameter': {'name': e.key, 'value': e.value},
      },
  ],
});

/// Stands for a route of another feature: shows its path.
class RouteProbe extends StatelessWidget {
  const RouteProbe(this.path, {super.key});

  final String path;

  @override
  Widget build(BuildContext context) => Scaffold(body: Text('route $path'));
}

/// Pumps the ride routes at [location]. [api] null means signed out.
/// Stations, bikes and the contract content come from the arguments; the
/// rest runs on the in-memory seams of [testOverrides].
Future<GoRouter> pumpRide(
  WidgetTester tester, {
  required String location,
  FakeRideApi? api,
  Contract? contract,
  List<Station> stations = const [],
  List<Bike> bikes = const [],
  RewardsConfiguration rules = const RewardsConfiguration([]),
  List<DefectTypeGroup> groups = const [],
  List<UserLocation> fixes = const [],
  Map<int, Offer> offers = const {},
  ScreenWake? screen,
  List<Override> overrides = const [],
  List<RouteBase> extra = const [],
  Map<String, String> prefs = const {},
}) async {
  final city = contract ?? rideContract();
  addTearDown(() => tester.pump(const Duration(seconds: 2)));
  final router = GoRouter(
    initialLocation: location,
    routes: [
      ...rideRoutes,
      for (final p in ['/', '/login', '/offers', '/activity'])
        GoRoute(path: p, builder: (_, _) => RouteProbe(p)),
      ...extra,
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...testOverrides(
          prefs: MemoryKeyValueStore({PrefKeys.city: city.name, ...prefs}),
          location: FakeLocationSource(fixes: fixes),
          screen: screen,
        ),
        currentContractProvider.overrideWithValue(city),
        accountKeyProvider.overrideWithValue(
          api == null ? null : (contract: api.contract, accountId: api.accountId),
        ),
        accountApiProvider.overrideWithValue(api),
        stationsProvider.overrideWith(
          (ref, _) =>
              StationsView(stations: stations, dataAt: null, fromCache: false, liveOk: true),
        ),
        stationBikesProvider.overrideWith((ref, _) async => bikes),
        rideRewardsRulesProvider.overrideWith((ref, _) async => rules),
        rideDefectGroupsProvider.overrideWith((ref, _) async => groups),
        rideOffersProvider.overrideWith((ref, _) async => offers),
        ...overrides,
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
  return router;
}
