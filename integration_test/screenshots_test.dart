// Screenshots of the website and the stores, on the emulator, with the
// fictional data of demo_data.dart and demo_account.dart: every Cyclocity
// call is answered in memory, only the map tiles and the street routes
// (OSRM) come from the network. Run by tool/screenshots/capture.sh, which
// captures the screen (status bar included) on each `BICLOU-SHOT <name>`
// line and the notification shade on each `BICLOU-SHADE <name>` line.

import 'dart:async';

import 'package:biclou/app/app.dart';
import 'package:biclou/app/router.dart';
import 'package:biclou/core/geo.dart';
import 'package:biclou/core/kv_store.dart';
import 'package:biclou/core/log/log.dart';
import 'package:biclou/core/pref_keys.dart';
import 'package:biclou/core/ride_alerts.dart';
import 'package:biclou/data/account/models/trip.dart';
import 'package:biclou/data/geo/place.dart';
import 'package:biclou/data/stations/bike.dart';
import 'package:biclou/data/stations/station.dart';
import 'package:biclou/data/stations/stations_api.dart';
import 'package:biclou/domain/stations_view.dart';
import 'package:biclou/features/city/city_screen.dart';
import 'package:biclou/features/station/station_panel.dart';
import 'package:biclou/l10n/generated/app_localizations.dart';
import 'package:biclou/platform/ride_alerts.dart';
import 'package:biclou/state/account.dart';
import 'package:biclou/state/appearance.dart';
import 'package:biclou/state/city_activity.dart';
import 'package:biclou/state/environment.dart';
import 'package:biclou/state/plan.dart';
import 'package:biclou/state/planner.dart';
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
import 'package:material_ui/material_ui.dart' show ListTile;
import 'package:path_provider/path_provider.dart';

import '../test/support/fakes.dart';
import 'demo_account.dart';
import 'demo_data.dart';

/// From the run's hour to 08:33: the app reads the time from `clock`, so
/// the captures show a morning whatever the hour of the run, and every
/// time on screen stays before the 08:41 of the status bar (capture.sh).
/// Back to zero for the system notifications, whose chronometer runs on
/// the phone's clock.
Duration _offset = Duration.zero;

void main() {
  final now = DateTime.now();
  _offset = DateTime(now.year, now.month, now.day, 8, 33).difference(now);
  // The binding and the tests are set up inside this zone, so the frames
  // and the test body read this clock.
  withClock(Clock(() => DateTime.now().add(_offset)), _screenshots);
}

void _screenshots() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  // Real frames: the map tiles load and the animations run as in the app.
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('screenshots', (tester) async {
    await initializeDateFormatting('fr');
    log
      ..console = debugPrint
      ..verbose = false;
    debugPrint('BICLOU-CLOCK ${clock.now()}');

    final api = DemoAccountApi(contract: 'toulouse');
    var stations = demoStations();
    final location = DemoLocationSource(demoHere);
    final alerts = SwitchRideAlerts(
      FakeRideAlerts(),
      LocalRideAlerts(wording: L10nRideAlertWording(lookupL10n(const Locale('fr')))),
    );
    await alerts.real.init();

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
          locationSourceProvider.overrideWithValue(location),
          screenWakeProvider.overrideWithValue(FakeScreenWake()),
          rideAlertsProvider.overrideWithValue(alerts),
          // Anything not answered below fails at once, offline.
          apiClientProvider.overrideWithValue(offlineApiClient()),
          diskCacheProvider.overrideWithValue(MemoryDiskCache()),
          stationsApiProvider.overrideWithValue(DemoStationsApi()),
          citySessionsProvider.overrideWith(
            () => FakeCitySessions(
              signedInCities({'toulouse': api.accountId, 'lyon': 'demo-account-lyon'}),
            ),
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
    final router = container.read(routerProvider);
    // The planner lives while a screen watches it; the test sets it
    // before the route screen opens.
    final planner = container.listen(plannerProvider, (_, _) {});
    addTearDown(planner.close);

    Future<void> wait(double seconds) =>
        tester.pump(Duration(milliseconds: (seconds * 1000).round()));

    Future<void> shot(String name) async {
      debugPrint('BICLOU-SHOT $name');
      await wait(3);
    }

    // The map, dark, then light.
    await wait(8);
    await shot('carte');
    container.read(themeSettingProvider.notifier).set(ThemeChoice.light);
    await wait(6);
    await shot('carte-clair');
    container.read(themeSettingProvider.notifier).set(ThemeChoice.dark);
    await wait(4);

    // The station sheet opened on its bikes.
    // From the middle snap to near the top one: the sheet snaps there
    // without scrolling its content.
    await tester.timedDrag(
      find.byType(StationSummary),
      const Offset(0, -420),
      const Duration(milliseconds: 600),
    );
    await wait(2.5);
    await shot('station');

    // A trip planned to the Muséum.
    container
        .read(plannerProvider.notifier)
        .choose(
          const Place(
            label: 'Muséum de Toulouse',
            detail: '35 Allées Jules Guesde, Toulouse',
            position: demoDestination,
            kind: PlaceKind.poi,
          ),
        );
    router.go('/plan/route');
    await wait(7);
    await shot('itineraire');

    // Releasing a bike, then a friend's.
    router.go('/unlock/$demoStation?bike=20186');
    await wait(3);
    await shot('liberer');
    // Through the map: the unlock route keeps its state across a `go` to
    // itself.
    router.go('/map');
    await wait(1);
    router.go('/unlock/$demoStation?bike=42565&friend=1');
    await wait(3);
    await shot('ami');

    // Riding to the Muséum: the planned station fills up on the way.
    final started = clock.now().subtract(const Duration(minutes: 7));
    const trip = 'demo-trip';
    stations = demoStations(demoCountsRiding);
    location.at = const LatLng(43.59905, 1.44585);
    api.ongoing = [
      OngoingTrip(
        id: trip,
        bikeNumber: 42565,
        bikeType: TripBikeType.electric,
        subscriptionId: 'demo-yearly',
        startStation: demoStation,
        startStand: 4,
        startedAt: started,
      ),
    ];
    container
        .read(activePlanControllerProvider.notifier)
        .start(
          const ActivePlan(
            contract: 'toulouse',
            destination: demoDestination,
            destinationLabel: 'Muséum de Toulouse',
            arrivalStation: demoArrival,
            departureStation: demoStation,
          ),
        );
    container
      ..invalidate(stationsProvider)
      ..invalidate(ongoingRidesProvider);
    router.go('/ride');
    await wait(5);
    await shot('trajet');

    // Docked at the station proposed instead: the end of the ride opens.
    api.finished = [_ended(trip, started, minutes: 11)];
    api.ongoing = const [];
    location.at = const LatLng(43.59245, 1.44912);
    container.invalidate(ongoingRidesProvider);
    await wait(7);
    await shot('fin-trajet');

    // The cities, down to the two the account is signed in to, with a
    // whole row at the top edge of the list.
    router.go('/city');
    await wait(2);
    final list = find.descendant(of: find.byType(CityScreen), matching: find.byType(Scrollable));
    final position = tester.state<ScrollableState>(list.first).position;
    // The extent of a list is an estimate until its last rows are laid out.
    var end = -1.0;
    while (end != position.maxScrollExtent) {
      end = position.maxScrollExtent;
      position.jumpTo(end);
      await tester.pump();
    }
    final edge = tester.getRect(list.first);
    final tiles = find.byType(ListTile);
    for (var i = 0; i < tiles.evaluate().length; i++) {
      final row = tester.getRect(tiles.at(i));
      if (row.top < edge.top && row.bottom > edge.top) {
        position.jumpTo(position.pixels - (edge.top - row.top));
        break;
      }
    }
    await wait(2.5);
    debugPrint(
      'BICLOU-GEOMETRY ville list ${edge.top}..${edge.bottom}, '
      'first row ${tester.getRect(tiles.first)}, last row ${tester.getRect(tiles.last)}',
    );
    await shot('ville');

    // The system notifications of a ride, as the phone shows them.
    router.go('/map');
    await wait(3);
    _offset = Duration.zero;
    log.verbose = true;
    alerts.live = true;
    const second = 'demo-trip-2';
    // Docked nine minutes after the start, at the time of the check.
    final secondStart = clock.now().subtract(const Duration(minutes: 9));
    api.ongoing = [
      OngoingTrip(
        id: second,
        bikeNumber: 20186,
        bikeType: TripBikeType.mechanical,
        subscriptionId: 'demo-yearly',
        startStation: demoStation,
        startStand: 1,
        startedAt: secondStart,
      ),
    ];
    container.invalidate(ongoingRidesProvider);
    // Android shows the notification of a new foreground service after up
    // to 10 s.
    await wait(13);
    debugPrint('BICLOU-SHADE notif-riding');
    await wait(8);
    api.finished = [_ended(second, secondStart, minutes: 9)];
    api.ongoing = const [];
    container.invalidate(ongoingRidesProvider);
    await wait(6);
    debugPrint('BICLOU-SHADE notif-docked');
    await wait(8);
    await alerts.real.cancelDocked(second);
    await alerts.real.clearRiding();
    debugPrint('BICLOU-DONE');
    await wait(1);
  }, timeout: const Timeout(Duration(minutes: 8)));
}

Trip _ended(String id, DateTime started, {required int minutes}) => Trip(
  id: id,
  status: TripStatus.finished,
  subscriptionId: 'demo-yearly',
  contractName: 'toulouse',
  bikeNumber: 42565,
  bikeType: TripBikeType.electric,
  startedAt: started,
  endedAt: started.add(Duration(minutes: minutes)),
  startStation: demoStation,
  endStation: demoArrivalElsewhere,
  startStand: 4,
  endStand: 7,
  startStationName: 'Lafayette',
  endStationName: 'Duméril - Lamarck',
  durationMinutes: minutes,
  price: 0,
  rewardsEarned: 0,
  isRated: false,
);

Future<AppEnvironment> _environment() async {
  final cache = await getApplicationCacheDirectory();
  final dir = cache.createTempSync('biclou-shots-');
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

/// Stands still at [at], with a fresh fix every two seconds.
final class DemoLocationSource implements LocationSource {
  DemoLocationSource(this.at);

  LatLng at;

  UserLocation _fix() => UserLocation(at, accuracy: 6, at: clock.now());

  @override
  Future<void> ensurePermission() async {}

  @override
  Future<UserLocation?> lastKnown() async => _fix();

  @override
  Stream<UserLocation> positions() async* {
    while (true) {
      yield _fix();
      await Future<void>.delayed(const Duration(seconds: 2));
    }
  }

  @override
  Future<void> openSettingsFor(String? code) async {}
}

/// The station catalogue in memory (the map itself reads
/// `stationsProvider`, overridden in the test).
final class DemoStationsApi implements StationsApi {
  @override
  Future<List<Object?>> contractsRaw() async => demoContracts();

  @override
  Future<List<Object?>> stationsRaw(String contract) async => const [];

  @override
  Future<LiveFeed> live(String contract) async =>
      LiveFeed(byNumber: const {}, updatedAt: clock.now().toUtc());

  @override
  Future<Set<int>> cardTerminals(String contract) async => const {};

  @override
  Future<List<Bike>> bikes(String contract, int station) async => demoBikes(station);

  @override
  Future<Station?> station(String contract, int number) async => null;
}

/// The fake notifications during the captures, the real ones once [live]
/// is set. Taps on a real notification are not followed.
final class SwitchRideAlerts implements RideAlerts {
  SwitchRideAlerts(this.fake, this.real);

  final RideAlerts fake;
  final LocalRideAlerts real;
  bool live = false;

  /// The target of a call, traced in the log of the run.
  RideAlerts _to(String call) {
    if (live) debugPrint('BICLOU-ALERT $call');
    return live ? real : fake;
  }

  @override
  Future<bool> requestPermission() => _to('permission').requestPermission();

  @override
  Future<void> showUnlocking(UnlockingAlert alert) => _to('unlocking').showUnlocking(alert);

  @override
  Future<void> showRiding(RidingAlert alert) => _to('riding').showRiding(alert);

  @override
  Future<void> clearRiding() => _to('clear').clearRiding();

  @override
  Future<void> keepAwake(Duration? span) => _to('awake').keepAwake(span);

  @override
  Future<void> showDocked(DockedAlert alert) => _to('docked').showDocked(alert);

  @override
  Future<void> cancelDocked(String tripId) => _to('cancel').cancelDocked(tripId);

  @override
  Future<void> showStillRiding(StillRidingAlert alert) => _to('still').showStillRiding(alert);

  @override
  Stream<RideAlertTap> get taps => fake.taps;

  @override
  Future<RideAlertTap?> launchTap() async => null;
}
