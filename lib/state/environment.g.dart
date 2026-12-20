// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'environment.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(appEnvironment)
final appEnvironmentProvider = AppEnvironmentProvider._();

final class AppEnvironmentProvider
    extends $FunctionalProvider<AppEnvironment, AppEnvironment, AppEnvironment>
    with $Provider<AppEnvironment> {
  AppEnvironmentProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appEnvironmentProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appEnvironmentHash();

  @$internal
  @override
  $ProviderElement<AppEnvironment> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AppEnvironment create(Ref ref) {
    return appEnvironment(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AppEnvironment value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AppEnvironment>(value),
    );
  }
}

String _$appEnvironmentHash() => r'acbc8b75e20f2b412ee7f7f922b9d3ea7c1a9294';

/// The HTTP stack (URLSession on iOS, dart:io elsewhere).
// keepAlive: process-wide constant.

@ProviderFor(httpStack)
final httpStackProvider = HttpStackProvider._();

/// The HTTP stack (URLSession on iOS, dart:io elsewhere).
// keepAlive: process-wide constant.

final class HttpStackProvider
    extends $FunctionalProvider<HttpStack, HttpStack, HttpStack>
    with $Provider<HttpStack> {
  /// The HTTP stack (URLSession on iOS, dart:io elsewhere).
  // keepAlive: process-wide constant.
  HttpStackProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'httpStackProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$httpStackHash();

  @$internal
  @override
  $ProviderElement<HttpStack> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  HttpStack create(Ref ref) {
    return httpStack(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HttpStack value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HttpStack>(value),
    );
  }
}

String _$httpStackHash() => r'07fd268125cc9dd0fe5e23ebc583c35287d928ea';

/// Preferences (shared_preferences in the app).
// keepAlive: process-wide service.

@ProviderFor(preferences)
final preferencesProvider = PreferencesProvider._();

/// Preferences (shared_preferences in the app).
// keepAlive: process-wide service.

final class PreferencesProvider
    extends $FunctionalProvider<KeyValueStore, KeyValueStore, KeyValueStore>
    with $Provider<KeyValueStore> {
  /// Preferences (shared_preferences in the app).
  // keepAlive: process-wide service.
  PreferencesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'preferencesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$preferencesHash();

  @$internal
  @override
  $ProviderElement<KeyValueStore> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  KeyValueStore create(Ref ref) {
    return preferences(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(KeyValueStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<KeyValueStore>(value),
    );
  }
}

String _$preferencesHash() => r'391251d9c166a5bb0d26c4020d09ede86c14a474';

/// Keychain / Keystore (flutter_secure_storage in the app).
// keepAlive: process-wide service.

@ProviderFor(secretStore)
final secretStoreProvider = SecretStoreProvider._();

/// Keychain / Keystore (flutter_secure_storage in the app).
// keepAlive: process-wide service.

final class SecretStoreProvider
    extends $FunctionalProvider<SecretStore, SecretStore, SecretStore>
    with $Provider<SecretStore> {
  /// Keychain / Keystore (flutter_secure_storage in the app).
  // keepAlive: process-wide service.
  SecretStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'secretStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$secretStoreHash();

  @$internal
  @override
  $ProviderElement<SecretStore> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SecretStore create(Ref ref) {
    return secretStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SecretStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SecretStore>(value),
    );
  }
}

String _$secretStoreHash() => r'83f83fe687d33e8d435f066e8b6b4e957ba30c36';

/// Device position (geolocator in the app).
// keepAlive: process-wide service.

@ProviderFor(locationSource)
final locationSourceProvider = LocationSourceProvider._();

/// Device position (geolocator in the app).
// keepAlive: process-wide service.

final class LocationSourceProvider
    extends $FunctionalProvider<LocationSource, LocationSource, LocationSource>
    with $Provider<LocationSource> {
  /// Device position (geolocator in the app).
  // keepAlive: process-wide service.
  LocationSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'locationSourceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$locationSourceHash();

  @$internal
  @override
  $ProviderElement<LocationSource> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  LocationSource create(Ref ref) {
    return locationSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LocationSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LocationSource>(value),
    );
  }
}

String _$locationSourceHash() => r'879a9918b1b547125b25487367c64a877c785b47';

/// Screen kept on (wakelock_plus in the app).
// keepAlive: process-wide service.

@ProviderFor(screenWake)
final screenWakeProvider = ScreenWakeProvider._();

/// Screen kept on (wakelock_plus in the app).
// keepAlive: process-wide service.

final class ScreenWakeProvider
    extends $FunctionalProvider<ScreenWake, ScreenWake, ScreenWake>
    with $Provider<ScreenWake> {
  /// Screen kept on (wakelock_plus in the app).
  // keepAlive: process-wide service.
  ScreenWakeProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'screenWakeProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$screenWakeHash();

  @$internal
  @override
  $ProviderElement<ScreenWake> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ScreenWake create(Ref ref) {
    return screenWake(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ScreenWake value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ScreenWake>(value),
    );
  }
}

String _$screenWakeHash() => r'd8e26ca855e8247643c25da90537f3e521d3fe8a';

/// System notifications of the ride, and on Android the foreground service
/// that keeps a ride followed in the background (flutter_local_notifications
/// in the app).
// keepAlive: process-wide service.

@ProviderFor(rideAlerts)
final rideAlertsProvider = RideAlertsProvider._();

/// System notifications of the ride, and on Android the foreground service
/// that keeps a ride followed in the background (flutter_local_notifications
/// in the app).
// keepAlive: process-wide service.

final class RideAlertsProvider
    extends $FunctionalProvider<RideAlerts, RideAlerts, RideAlerts>
    with $Provider<RideAlerts> {
  /// System notifications of the ride, and on Android the foreground service
  /// that keeps a ride followed in the background (flutter_local_notifications
  /// in the app).
  // keepAlive: process-wide service.
  RideAlertsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'rideAlertsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$rideAlertsHash();

  @$internal
  @override
  $ProviderElement<RideAlerts> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  RideAlerts create(Ref ref) {
    return rideAlerts(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RideAlerts value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RideAlerts>(value),
    );
  }
}

String _$rideAlertsHash() => r'bc46b11b1bf35b279359012935949da3bd8e55c9';

/// GitHub APK self-updater seam (Android APK builds only).
// keepAlive: process-wide service.

@ProviderFor(appUpdater)
final appUpdaterProvider = AppUpdaterProvider._();

/// GitHub APK self-updater seam (Android APK builds only).
// keepAlive: process-wide service.

final class AppUpdaterProvider
    extends $FunctionalProvider<AppUpdater, AppUpdater, AppUpdater>
    with $Provider<AppUpdater> {
  /// GitHub APK self-updater seam (Android APK builds only).
  // keepAlive: process-wide service.
  AppUpdaterProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appUpdaterProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appUpdaterHash();

  @$internal
  @override
  $ProviderElement<AppUpdater> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AppUpdater create(Ref ref) {
    return appUpdater(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AppUpdater value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AppUpdater>(value),
    );
  }
}

String _$appUpdaterHash() => r'81e14513789affda45143684196f0adb7a5fc5ba';

/// Store version lookup seam (Google Play and App Store via `upgrader`).
// keepAlive: process-wide service.

@ProviderFor(storeUpdateLookup)
final storeUpdateLookupProvider = StoreUpdateLookupProvider._();

/// Store version lookup seam (Google Play and App Store via `upgrader`).
// keepAlive: process-wide service.

final class StoreUpdateLookupProvider
    extends
        $FunctionalProvider<
          StoreUpdateLookup,
          StoreUpdateLookup,
          StoreUpdateLookup
        >
    with $Provider<StoreUpdateLookup> {
  /// Store version lookup seam (Google Play and App Store via `upgrader`).
  // keepAlive: process-wide service.
  StoreUpdateLookupProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'storeUpdateLookupProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$storeUpdateLookupHash();

  @$internal
  @override
  $ProviderElement<StoreUpdateLookup> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  StoreUpdateLookup create(Ref ref) {
    return storeUpdateLookup(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(StoreUpdateLookup value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<StoreUpdateLookup>(value),
    );
  }
}

String _$storeUpdateLookupHash() => r'3c51cb236cfbdde1250da9415883df831ab9a3a6';
