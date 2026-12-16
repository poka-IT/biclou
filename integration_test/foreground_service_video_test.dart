// The video of the ride's foreground service that Google Play asks for
// with the declaration of FOREGROUND_SERVICE_SPECIAL_USE, on the emulator,
// with the fictional data of demo_data.dart and demo_account.dart and the
// real notifications of lib/platform/ride_alerts.dart. Run by
// tool/screenshots/record_fgs.sh, which does each `BICLOU-FGS <step>` the
// test prints: start the screen recording, press Home, open or close the
// notification shade, stop the recording and bring the app back.
//
// The story: a ride in progress on the ride screen; the user leaves the
// app, the shade shows the ride notification of the foreground service;
// the bike is docked, the end of ride notification shows and the ride one
// goes.
//
// Out of the front the app draws nothing: Flutter stops scheduling frames
// once the app is paused. The fully live frame policy asks the engine for
// a frame after each one and would go on drawing. So the background runs
// on `onlyPumps` and plain timers, never `tester.pump`, which would wait
// for a frame, and the test ends with the app back in front.
//
// With frames drawn in the background, the end screen the ride screen
// opens at the dock crashed the raster thread (SIGSEGV after "call to
// OpenGL ES API with no current context", 2026-12-14, again 2026-12-16):
// its page transition took a snapshot with no surface. The transitions
// no longer snapshot (lib/ui/theme/theme.dart); the same run, frames kept
// in the background, then ended without a crash (2026-12-16).

import 'package:biclou/app/app.dart';
import 'package:biclou/app/router.dart';
import 'package:biclou/core/kv_store.dart';
import 'package:biclou/core/log/log.dart';
import 'package:biclou/core/pref_keys.dart';
import 'package:biclou/data/account/models/trip.dart';
import 'package:biclou/data/stations/station.dart';
import 'package:biclou/domain/stations_view.dart';
import 'package:biclou/l10n/generated/app_localizations.dart';
import 'package:biclou/platform/ride_alerts.dart';
import 'package:biclou/state/account.dart';
import 'package:biclou/state/city_activity.dart';
import 'package:biclou/state/environment.dart';
import 'package:biclou/state/ride.dart';
import 'package:biclou/state/services.dart';
import 'package:biclou/state/session.dart';
import 'package:biclou/state/stations.dart';
import 'package:biclou/ui/ride_alert_text.dart';
import 'package:clock/clock.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:latlong2/latlong.dart';
import 'package:path_provider/path_provider.dart';

import '../test/support/fakes.dart';
import 'demo_account.dart';
import 'demo_data.dart';
import 'screenshots_test.dart' show DemoLocationSource, DemoStationsApi, SwitchRideAlerts;

const _trip = 'demo-trip';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  // Real frames: the map tiles load and the chronometer runs as in the app.
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('foreground service video', (tester) async {
    await initializeDateFormatting('fr');
    log
      ..console = debugPrint
      ..verbose = true;

    // On the phone's clock, which runs the notification's chronometer.
    final started = clock.now().subtract(const Duration(minutes: 6));
    final api = DemoAccountApi(contract: 'toulouse')
      ..ongoing = [
        OngoingTrip(
          id: _trip,
          bikeNumber: 42565,
          bikeType: TripBikeType.electric,
          subscriptionId: 'demo-yearly',
          startStation: demoStation,
          startStand: 4,
          startedAt: started,
        ),
      ];
    final stations = demoStations(demoCountsRiding);
    // The real notifications from the start; each call is traced in the
    // log of the run (`BICLOU-ALERT`).
    final alerts = SwitchRideAlerts(
      FakeRideAlerts(),
      LocalRideAlerts(wording: L10nRideAlertWording(lookupL10n(const Locale('fr')))),
    )..live = true;
    await alerts.real.init();
    // The end of ride notification of a previous run that died before
    // removing it.
    await alerts.real.cancelDocked(_trip);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appEnvironmentProvider.overrideWithValue(await _environment()),
          // The map tiles come from the network, over dart:io.
          httpStackProvider.overrideWithValue(HttpStack.io),
          preferencesProvider.overrideWithValue(
            MemoryKeyValueStore({PrefKeys.city: 'toulouse', PrefKeys.theme: 'dark'}),
          ),
          secretStoreProvider.overrideWithValue(MemorySecretStore()),
          locationSourceProvider.overrideWithValue(
            DemoLocationSource(const LatLng(43.59905, 1.44585)),
          ),
          screenWakeProvider.overrideWithValue(FakeScreenWake()),
          rideAlertsProvider.overrideWithValue(alerts),
          // Anything not answered below fails at once, offline.
          apiClientProvider.overrideWithValue(offlineApiClient()),
          diskCacheProvider.overrideWithValue(MemoryDiskCache()),
          stationsApiProvider.overrideWithValue(DemoStationsApi()),
          citySessionsProvider.overrideWith(
            () => FakeCitySessions(signedInCities({'toulouse': api.accountId})),
          ),
          accountApiProvider.overrideWithValue(api),
          cityAccountApiProvider.overrideWith(
            (ref, contract) => contract == api.contract ? api : DemoAccountApi(contract: contract),
          ),
          stationsProvider.overrideWith(
            (ref, _) => StationsView(
              stations: stations,
              dataAt: clock.now().toUtc(),
              fromCache: false,
              liveOk: true,
            ),
          ),
          networkCatalogProvider.overrideWith(
            (ref, _) async => Catalog(const [], clock.now().toUtc()),
          ),
          liveFeedProvider.overrideWith(
            (ref, _) async => LiveFeed(byNumber: const {}, updatedAt: clock.now().toUtc()),
          ),
          cardTerminalsProvider.overrideWith((ref, _) async => const <int>{}),
          stationBikesProvider.overrideWith((ref, key) async => demoBikes(key.station)),
          rideRewardsRulesProvider.overrideWith((ref, _) async => demoRewardRules),
          rideDefectGroupsProvider.overrideWith((ref, _) async => const []),
          rideOffersProvider.overrideWith((ref, _) async => {for (final o in demoOffers) o.id: o}),
        ],
        retry: (_, _) => null,
        child: const BiclouApp(),
      ),
    );
    final container = ProviderScope.containerOf(tester.element(find.byType(BiclouApp)));

    Duration seconds(double s) => Duration(milliseconds: (s * 1000).round());
    // In front: frames drawn while waiting.
    Future<void> inFront(double s) => tester.pump(seconds(s));
    // In the background: no frame comes, a plain timer.
    Future<void> behind(double s) => Future<void>.delayed(seconds(s));
    void step(String name) => debugPrint('BICLOU-FGS $name');

    // 1. The ride screen. The ride watcher has started the foreground
    // service at the first read of trips/ongoing; Android shows the
    // notification of a new service after up to 10 s, before Home.
    await inFront(3);
    container.read(routerProvider).go('/ride');
    await inFront(9);
    step('record');
    await inFront(8);

    // 2. Home, then the shade: the ride in progress, its chronometer.
    // Frames only when pumped, as the app out of the front.
    binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.onlyPumps;
    step('home');
    await behind(4);
    step('shade');
    await behind(8);
    step('collapse');
    await behind(3);

    // 3. Docked at Duméril - Lamarck: trips/ongoing no longer has the
    // trip, the history has it. Read at once here, where the background
    // poll reads within 20 s (rideBackgroundPollPeriod).
    api
      ..finished = [_ended(started)]
      ..ongoing = const [];
    container.invalidate(ongoingRidesProvider);
    step('docked');
    await behind(6);
    step('shade');
    await behind(8);
    step('stop');

    // The script brings the app back: the end of the test draws frames.
    final deadline = clock.now().add(const Duration(seconds: 30));
    while (binding.lifecycleState != AppLifecycleState.resumed && clock.now().isBefore(deadline)) {
      await behind(0.5);
    }
    expect(binding.lifecycleState, AppLifecycleState.resumed, reason: 'app back in front');
    binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
    await inFront(2);
    await alerts.real.cancelDocked(_trip);
    step('done');
  }, timeout: const Timeout(Duration(minutes: 4)));
}

/// The ride as the history has it once docked, now.
Trip _ended(DateTime started) {
  final ended = clock.now();
  return Trip(
    id: _trip,
    status: TripStatus.finished,
    subscriptionId: 'demo-yearly',
    contractName: 'toulouse',
    bikeNumber: 42565,
    bikeType: TripBikeType.electric,
    startedAt: started,
    endedAt: ended,
    startStation: demoStation,
    endStation: demoArrivalElsewhere,
    startStand: 4,
    endStand: 7,
    startStationName: 'Lafayette',
    endStationName: 'Duméril - Lamarck',
    durationMinutes: ended.difference(started).inMinutes,
    price: 0,
    rewardsEarned: 0,
    isRated: false,
  );
}

Future<AppEnvironment> _environment() async {
  final cache = await getApplicationCacheDirectory();
  final dir = cache.createTempSync('biclou-fgs-');
  const key = String.fromEnvironment('CARTO_KEY');
  return AppEnvironment(
    supportDir: dir,
    cacheDir: dir,
    logDir: dir,
    appVersion: '1.0.1',
    buildNumber: '2',
    userAgent: 'Biclou/1.0.1 (android)',
    device: const {},
    cartoKey: key.trim().isEmpty ? null : key.trim(),
  );
}
