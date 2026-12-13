// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'location.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The user's position while someone listens (the map, the planner, the
/// unlock screen). Paused with its listeners, so it does not drain the
/// battery behind other screens. Throws an `AppFailure` of kind `location`
/// when the permission or the service is missing.

@ProviderFor(userLocation)
final userLocationProvider = UserLocationProvider._();

/// The user's position while someone listens (the map, the planner, the
/// unlock screen). Paused with its listeners, so it does not drain the
/// battery behind other screens. Throws an `AppFailure` of kind `location`
/// when the permission or the service is missing.

final class UserLocationProvider
    extends
        $FunctionalProvider<
          AsyncValue<UserLocation>,
          UserLocation,
          Stream<UserLocation>
        >
    with $FutureModifier<UserLocation>, $StreamProvider<UserLocation> {
  /// The user's position while someone listens (the map, the planner, the
  /// unlock screen). Paused with its listeners, so it does not drain the
  /// battery behind other screens. Throws an `AppFailure` of kind `location`
  /// when the permission or the service is missing.
  UserLocationProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'userLocationProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$userLocationHash();

  @$internal
  @override
  $StreamProviderElement<UserLocation> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<UserLocation> create(Ref ref) {
    return userLocation(ref);
  }
}

String _$userLocationHash() => r'325d216556df09f80fafb90cfc4bc66d9de3d0ac';

/// The last position saved on disk (about 100 m precision), for the first
/// camera before any fix.

@ProviderFor(savedPosition)
final savedPositionProvider = SavedPositionProvider._();

/// The last position saved on disk (about 100 m precision), for the first
/// camera before any fix.

final class SavedPositionProvider
    extends $FunctionalProvider<LatLng?, LatLng?, LatLng?>
    with $Provider<LatLng?> {
  /// The last position saved on disk (about 100 m precision), for the first
  /// camera before any fix.
  SavedPositionProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'savedPositionProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$savedPositionHash();

  @$internal
  @override
  $ProviderElement<LatLng?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  LatLng? create(Ref ref) {
    return savedPosition(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LatLng? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LatLng?>(value),
    );
  }
}

String _$savedPositionHash() => r'844f11e1ebc17dfc71be270e57149106e43219c4';
