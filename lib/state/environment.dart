import 'dart:io';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../core/geo.dart';
import '../core/kv_store.dart';
import '../core/ride_alerts.dart';
import '../core/screen_wake.dart';
import '../data/auth/identity_store.dart';

part 'environment.g.dart';

/// Everything resolved before the first frame: directories, build and
/// device identity. Built once by `bootstrap()` (lib/app/bootstrap.dart).
final class AppEnvironment {
  const AppEnvironment({
    required this.supportDir,
    required this.cacheDir,
    required this.logDir,
    required this.appVersion,
    required this.buildNumber,
    required this.userAgent,
    required this.device,
    this.previousCrash,
    this.cartoKey,
  });

  final Directory supportDir;
  final Directory cacheDir;
  final Directory logDir;
  final String appVersion;
  final String buildNumber;

  /// `Biclou/<version> (<os> <os version>)`: honest, and accepted by the
  /// operator's firewall (measured, docs/api.md §2.4).
  final String userAgent;

  /// Model, OS and version, for the diagnostic bundle.
  final Map<String, Object?> device;

  /// Crash report left by the previous run, if it crashed.
  final Map<String, Object?>? previousCrash;

  /// Key of the CARTO basemaps, given at build time
  /// (`--dart-define-from-file=keys.json`, docs/api.md §11.2). Null without
  /// one: the maps then use Esri's light or dark grey canvas. Never logged.
  final String? cartoKey;
}

// The providers below are the seams between the app and the platform.
// main() overrides them with the plugin adapters of lib/platform; tests
// override them with in-memory fakes. None has a default on purpose: a
// missing override fails loudly instead of touching a real plugin.

// keepAlive: process-wide constant.
@Riverpod(keepAlive: true)
AppEnvironment appEnvironment(Ref ref) =>
    throw UnimplementedError('override appEnvironmentProvider');

/// Preferences (shared_preferences in the app).
// keepAlive: process-wide service.
@Riverpod(keepAlive: true)
KeyValueStore preferences(Ref ref) => throw UnimplementedError('override preferencesProvider');

/// Keychain / Keystore (flutter_secure_storage in the app).
// keepAlive: process-wide service.
@Riverpod(keepAlive: true)
SecretStore secretStore(Ref ref) => throw UnimplementedError('override secretStoreProvider');

/// Device position (geolocator in the app).
// keepAlive: process-wide service.
@Riverpod(keepAlive: true)
LocationSource locationSource(Ref ref) =>
    throw UnimplementedError('override locationSourceProvider');

/// Screen kept on (wakelock_plus in the app).
// keepAlive: process-wide service.
@Riverpod(keepAlive: true)
ScreenWake screenWake(Ref ref) => throw UnimplementedError('override screenWakeProvider');

/// System notifications of the ride, and on Android the foreground service
/// that keeps a ride followed in the background (flutter_local_notifications
/// in the app).
// keepAlive: process-wide service.
@Riverpod(keepAlive: true)
RideAlerts rideAlerts(Ref ref) => throw UnimplementedError('override rideAlertsProvider');
