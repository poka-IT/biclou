import 'dart:async';
import 'dart:io';

import 'package:biclou/core/app_updater.dart';
import 'package:biclou/core/error/failure.dart';
import 'package:biclou/core/geo.dart';
import 'package:biclou/core/kv_store.dart';
import 'package:biclou/core/ride_alerts.dart';
import 'package:biclou/core/screen_wake.dart';
import 'package:biclou/data/api/api_client.dart';
import 'package:biclou/data/auth/identity_store.dart';
import 'package:biclou/data/cache/disk_cache.dart';
import 'package:biclou/data/geo/street_router.dart';
import 'package:biclou/data/stations/bike.dart';
import 'package:biclou/data/stations/station.dart';
import 'package:biclou/data/stations/stations_api.dart';
import 'package:biclou/data/update/github_releases.dart';
import 'package:biclou/state/environment.dart';
import 'package:biclou/state/routing.dart';
import 'package:biclou/state/services.dart';
import 'package:biclou/state/session.dart';
import 'package:clock/clock.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:latlong2/latlong.dart';

import 'fake_http.dart';

/// In-memory [SecretStore].
final class MemorySecretStore implements SecretStore {
  final values = <String, String>{};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String? value) async =>
      value == null ? values.remove(key) : values[key] = value;
}

/// A [LocationSource] that never gets a fix unless told to.
final class FakeLocationSource implements LocationSource {
  FakeLocationSource({this.fixes = const [], this.refusal, this.firstFixAfter});

  final List<UserLocation> fixes;

  /// Delay before the first fix, as on a device warming up its receiver.
  final Duration? firstFixAfter;

  /// Thrown by [ensurePermission] when set.
  final Object? refusal;
  final opened = <String?>[];

  @override
  Future<void> ensurePermission() async {
    if (refusal != null) throw refusal!;
  }

  @override
  Future<UserLocation?> lastKnown() async => null;

  @override
  Stream<UserLocation> positions() {
    final delay = firstFixAfter;
    if (delay == null) return Stream.fromIterable(fixes);
    return Stream.fromFuture(Future<void>.delayed(delay))
        .asyncExpand((_) => Stream.fromIterable(fixes));
  }

  @override
  Future<void> openSettingsFor(String? code) async => opened.add(code);
}

/// A [DiskCache] kept in memory: real file I/O never completes inside the
/// fake clock of a widget test.
final class MemoryDiskCache implements DiskCache {
  final entries = <String, Cached<Object?>>{};

  @override
  Directory get dir => Directory.systemTemp;

  @override
  Future<Cached<Object?>?> read(String key) async => entries[key];

  @override
  Future<void> write(String key, Object? data) async => entries[key] = Cached(data, clock.now());

  @override
  Future<void> remove(String key) async => entries.remove(key);

  @override
  Future<void> removePrefix(String prefix) async =>
      entries.removeWhere((k, _) => k.startsWith(prefix));
}

/// A [StationsApi] answering canned data.
final class FakeStationsApi implements StationsApi {
  FakeStationsApi({
    this.contracts = const [],
    this.stations = const [],
    LiveFeed? feed,
    this.terminals = const {},
    this.contractsDelay,
  }) : feed = feed ?? LiveFeed(byNumber: const {}, updatedAt: DateTime.utc(2026));

  final List<Object?> contracts;
  final List<Object?> stations;
  final LiveFeed feed;
  final Set<int> terminals;

  /// The contract list answers after this, as on a cold start without
  /// cache: screens are built before the city is known.
  final Duration? contractsDelay;

  @override
  Future<Set<int>> cardTerminals(String contract) async => terminals;

  @override
  Future<List<Object?>> contractsRaw() async {
    if (contractsDelay case final delay?) await Future<void>.delayed(delay);
    return contracts;
  }

  @override
  Future<List<Object?>> stationsRaw(String contract) async => stations;

  @override
  Future<LiveFeed> live(String contract) async => feed;

  @override
  Future<List<Bike>> bikes(String contract, int station) async => const [];

  @override
  Future<Station?> station(String contract, int number) async => null;
}

AppEnvironment testEnvironment() {
  final dir = Directory.systemTemp.createTempSync('biclou-test-');
  return AppEnvironment(
    supportDir: dir,
    cacheDir: Directory('${dir.path}/cache')..createSync(),
    logDir: Directory('${dir.path}/logs')..createSync(),
    appVersion: '0.0.0',
    buildNumber: '0',
    userAgent: 'Biclou/test',
    device: const {},
  );
}

/// An [ApiClient] that never touches the network: every route answers
/// `418 test.noNetwork` (no retry), unless [respond] says otherwise.
ApiClient offlineApiClient([Responder? respond]) =>
    fakeClient(FakeAdapter(respond ?? (_) => FakeResponse.error(418, 'test.noNetwork')));

/// Records what the app asked of the screen.
final class FakeScreenWake implements ScreenWake {
  final calls = <bool>[];

  /// The last request: whether the screen is kept on now.
  bool get on => calls.isNotEmpty && calls.last;

  @override
  Future<void> keepOn(bool on) async => calls.add(on);
}

/// Records the ride notifications the app asked for; [granted] answers the
/// permission request.
final class FakeRideAlerts implements RideAlerts {
  FakeRideAlerts({this.granted = true});

  bool granted;
  int permissionRequests = 0;

  /// The ride in progress notification now: null when none.
  RidingAlert? riding;

  /// The unlock in progress notification now: null when none.
  UnlockingAlert? unlocking;

  /// Every call, in order: `unlocking`, `riding`, `clear`, `docked`, `cancel`, `still`.
  final calls = <String>[];
  final unlockingShown = <UnlockingAlert>[];
  final ridingShown = <RidingAlert>[];
  final docked = <DockedAlert>[];
  final cancelled = <String>[];
  final still = <StillRidingAlert>[];
  final tapController = StreamController<RideAlertTap>.broadcast();
  RideAlertTap? launch;

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return granted;
  }

  @override
  Future<void> showUnlocking(UnlockingAlert alert) async {
    calls.add('unlocking');
    unlockingShown.add(alert);
    unlocking = alert;
    riding = null;
  }

  @override
  Future<void> showRiding(RidingAlert alert) async {
    calls.add('riding');
    ridingShown.add(alert);
    riding = alert;
    unlocking = null;
  }

  @override
  Future<void> clearRiding() async {
    calls.add('clear');
    riding = null;
    unlocking = null;
  }

  /// The span of each [keepAwake] call, in order (not in [calls]).
  final awake = <Duration?>[];

  @override
  Future<void> keepAwake(Duration? span) async => awake.add(span);

  @override
  Future<void> showDocked(DockedAlert alert) async {
    calls.add('docked');
    docked.add(alert);
  }

  @override
  Future<void> cancelDocked(String tripId) async {
    calls.add('cancel');
    cancelled.add(tripId);
  }

  @override
  Future<void> showStillRiding(StillRidingAlert alert) async {
    calls.add('still');
    still.add(alert);
  }

  @override
  Stream<RideAlertTap> get taps => tapController.stream;

  @override
  Future<RideAlertTap?> launchTap() async => launch;

  Future<void> close() => tapController.close();
}

/// In-memory [AppUpdater]: ineligible by default so unrelated widget tests
/// stay quiet and never touch GitHub.
final class FakeAppUpdater implements AppUpdater {
  FakeAppUpdater({
    this.info = const AppInstallInfo(
      isAndroid: false,
      compileEnabled: false,
      isReleaseBuild: false,
    ),
    this.canInstall = true,
    this.signatureMatches = true,
    this.installError,
  });

  AppInstallInfo info;
  bool canInstall;
  bool signatureMatches;
  Object? installError;
  int permissionSettingsOpened = 0;
  final installedPaths = <String>[];

  @override
  Future<AppInstallInfo> installInfo() async => info;

  @override
  Future<bool> canRequestPackageInstalls() async => canInstall;

  @override
  Future<void> openInstallPermissionSettings() async => permissionSettingsOpened++;

  @override
  Future<bool> verifyApkSignatureMatchesApp(String apkPath) async => signatureMatches;

  @override
  Future<void> installApk(String apkPath) async {
    if (installError != null) throw installError!;
    installedPaths.add(apkPath);
  }
}

/// In-memory [GitHubReleasesClient] that never hits the network.
final class FakeGitHubReleasesClient implements GitHubReleasesClient {
  FakeGitHubReleasesClient({
    this.fetchResult = const GitHubReleaseFetched(null),
    this.fetchError,
    this.apkBytes,
    this.downloadError,
  });

  GitHubReleaseFetch fetchResult;
  Object? fetchError;
  List<int>? apkBytes;
  Object? downloadError;
  final fetchEtags = <String?>[];
  final downloadedUrls = <Uri>[];

  @override
  String get baseUrl => GitHubReleasesClient.defaultBaseUrl;

  @override
  String get repo => GitHubReleasesClient.defaultRepo;

  @override
  String get userAgent => 'Biclou/test';

  @override
  Future<GitHubReleaseFetch> fetchLatest({String? etag, CancelToken? cancel}) async {
    fetchEtags.add(etag);
    if (fetchError != null) throw fetchError!;
    return fetchResult;
  }

  @override
  Future<File> downloadApk(
    Uri url,
    File destination, {
    String? expectedSha256,
    void Function(int received, int total)? onProgress,
    CancelToken? cancel,
  }) async {
    downloadedUrls.add(url);
    if (downloadError != null) throw downloadError!;
    final bytes = apkBytes ?? const [0x50, 0x4B, 0x03, 0x04];
    destination.parent.createSync(recursive: true);
    onProgress?.call(bytes.length ~/ 2, bytes.length);
    destination.writeAsBytesSync(bytes);
    onProgress?.call(bytes.length, bytes.length);
    return destination;
  }
}

/// In-memory [StoreUpdateLookup] that never hits the network.
final class FakeStoreUpdateLookup implements StoreUpdateLookup {
  FakeStoreUpdateLookup({this.result, this.error});

  StoreUpdateInfo? result;
  Object? error;
  final requestedChannels = <UpdateChannel>[];

  @override
  Future<StoreUpdateInfo?> fetchLatest(UpdateChannel channel) async {
    requestedChannels.add(channel);
    if (error != null) throw error!;
    return result;
  }
}

/// The platform seams plus the network services, all in memory. A
/// provider built on [apiClientProvider] that a test does not replace gets
/// [offlineApiClient], so a widget test never reaches the real API.
List<Override> testOverrides({
  KeyValueStore? prefs,
  LocationSource? location,
  StationsApi? stationsApi,
  ApiClient? api,
  ScreenWake? screen,
  StreetRouter? router,
  SecretStore? secrets,
  RideAlerts? alerts,
  AppUpdater? updater,
  StoreUpdateLookup? storeUpdateLookup,
  GitHubReleasesClient? githubReleases,
  AppEnvironment? env,
}) => [
  appEnvironmentProvider.overrideWithValue(env ?? testEnvironment()),
  // dart:io, as on Android: the services tests read are faked above it.
  httpStackProvider.overrideWithValue(HttpStack.io),
  preferencesProvider.overrideWithValue(prefs ?? MemoryKeyValueStore()),
  secretStoreProvider.overrideWithValue(secrets ?? MemorySecretStore()),
  locationSourceProvider.overrideWithValue(location ?? FakeLocationSource()),
  screenWakeProvider.overrideWithValue(screen ?? FakeScreenWake()),
  rideAlertsProvider.overrideWithValue(alerts ?? FakeRideAlerts()),
  appUpdaterProvider.overrideWithValue(updater ?? FakeAppUpdater()),
  storeUpdateLookupProvider.overrideWithValue(storeUpdateLookup ?? FakeStoreUpdateLookup()),
  apiClientProvider.overrideWithValue(api ?? offlineApiClient()),
  stationsApiProvider.overrideWithValue(stationsApi ?? FakeStationsApi()),
  diskCacheProvider.overrideWithValue(MemoryDiskCache()),
  streetRouterProvider.overrideWithValue(router ?? FakeStreetRouter()),
  githubReleasesProvider.overrideWithValue(githubReleases ?? FakeGitHubReleasesClient()),
];

/// Answers every leg at once with the straight segment, or fails with
/// [failure]; records the legs asked.
final class FakeStreetRouter implements StreetRouter {
  FakeStreetRouter({this.failure});

  final AppFailure? failure;
  final legs = <(LatLng, LatLng, TravelMode)>[];

  @override
  String get baseUrl => StreetRouter.defaultBaseUrl;

  @override
  String get userAgent => 'Biclou/test';

  @override
  Future<StreetRoute> route(LatLng from, LatLng to, TravelMode mode, {CancelToken? cancel}) async {
    legs.add((from, to, mode));
    final f = failure;
    if (f != null) throw f;
    final metres = metresBetween(from, to);
    return StreetRoute(
      points: [from, to],
      metres: metres,
      duration: mode == TravelMode.foot ? walkingTime(metres) : cyclingTime(metres),
    );
  }
}

/// A container for state tests, disposed with the test.
ProviderContainer testContainer({List<Override> overrides = const []}) =>
    ProviderContainer(overrides: overrides, retry: (_, _) => null);

/// The signed-in cities fixed to [initial]; sign-outs are recorded and
/// applied.
class FakeCitySessions extends CitySessions {
  FakeCitySessions(this.initial);

  final SignedInCities initial;
  final signOuts = <String>[];
  // ignore: riverpod_lint/avoid_public_notifier_properties
  int signOutAlls = 0;

  @override
  SignedInCities build() => initial;

  @override
  Future<void> signOut(String contract) async {
    signOuts.add(contract);
    state = SignedInCities({...state.byContract}..remove(contract));
  }

  @override
  Future<void> signOutAll() async {
    signOutAlls++;
    state = SignedInCities(const {});
  }
}

/// Signed in to each of [accounts] (contract to account id).
SignedInCities signedInCities(Map<String, String> accounts) => SignedInCities({
  for (final MapEntry(key: contract, value: id) in accounts.entries)
    contract: SignedIn(contract: contract, accountId: id),
});
