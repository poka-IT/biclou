// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'map_state.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(MapFilterChoice)
final mapFilterChoiceProvider = MapFilterChoiceProvider._();

final class MapFilterChoiceProvider
    extends $NotifierProvider<MapFilterChoice, MapFilter> {
  MapFilterChoiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'mapFilterChoiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$mapFilterChoiceHash();

  @$internal
  @override
  MapFilterChoice create() => MapFilterChoice();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MapFilter value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MapFilter>(value),
    );
  }
}

String _$mapFilterChoiceHash() => r'8e87487ea36b5ef59ca68113cde07b22a5e3e9ed';

abstract class _$MapFilterChoice extends $Notifier<MapFilter> {
  MapFilter build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<MapFilter, MapFilter>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<MapFilter, MapFilter>,
              MapFilter,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The station the user tapped, by number. Null shows the nearest one.

@ProviderFor(SelectedStation)
final selectedStationProvider = SelectedStationProvider._();

/// The station the user tapped, by number. Null shows the nearest one.
final class SelectedStationProvider
    extends $NotifierProvider<SelectedStation, int?> {
  /// The station the user tapped, by number. Null shows the nearest one.
  SelectedStationProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'selectedStationProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$selectedStationHash();

  @$internal
  @override
  SelectedStation create() => SelectedStation();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int?>(value),
    );
  }
}

String _$selectedStationHash() => r'736451361759d6ed8f70c9c58e9dee40294ccafc';

/// The station the user tapped, by number. Null shows the nearest one.

abstract class _$SelectedStation extends $Notifier<int?> {
  int? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<int?, int?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<int?, int?>,
              int?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The nearest usable station for the current filter, from the last fix.

@ProviderFor(nearestStation)
final nearestStationProvider = NearestStationFamily._();

/// The nearest usable station for the current filter, from the last fix.

final class NearestStationProvider
    extends $FunctionalProvider<NearbyStation?, NearbyStation?, NearbyStation?>
    with $Provider<NearbyStation?> {
  /// The nearest usable station for the current filter, from the last fix.
  NearestStationProvider._({
    required NearestStationFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'nearestStationProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$nearestStationHash();

  @override
  String toString() {
    return r'nearestStationProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<NearbyStation?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  NearbyStation? create(Ref ref) {
    final argument = this.argument as String;
    return nearestStation(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(NearbyStation? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<NearbyStation?>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is NearestStationProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$nearestStationHash() => r'c8bf4495d1218020d7fcd1a8b2c99a81f16a1150';

/// The nearest usable station for the current filter, from the last fix.

final class NearestStationFamily extends $Family
    with $FunctionalFamilyOverride<NearbyStation?, String> {
  NearestStationFamily._()
    : super(
        retry: null,
        name: r'nearestStationProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The nearest usable station for the current filter, from the last fix.

  NearestStationProvider call(String contract) =>
      NearestStationProvider._(argument: contract, from: this);

  @override
  String toString() => r'nearestStationProvider';
}

/// Whether a ride is in progress: the map switches to its riding mode
/// (docks shown, camera following the rider, where to dock in the sheet).

@ProviderFor(riding)
final ridingProvider = RidingProvider._();

/// Whether a ride is in progress: the map switches to its riding mode
/// (docks shown, camera following the rider, where to dock in the sheet).

final class RidingProvider extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Whether a ride is in progress: the map switches to its riding mode
  /// (docks shown, camera following the rider, where to dock in the sheet).
  RidingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'ridingProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$ridingHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return riding(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$ridingHash() => r'3adb3361d7f5070e4965ab445da5d753bbe8eb1e';

/// During a ride, the closest station and the closest one with a free dock,
/// from the last fix ([dockingHint]). Null without a fix.

@ProviderFor(rideDocking)
final rideDockingProvider = RideDockingFamily._();

/// During a ride, the closest station and the closest one with a free dock,
/// from the last fix ([dockingHint]). Null without a fix.

final class RideDockingProvider
    extends $FunctionalProvider<DockingHint?, DockingHint?, DockingHint?>
    with $Provider<DockingHint?> {
  /// During a ride, the closest station and the closest one with a free dock,
  /// from the last fix ([dockingHint]). Null without a fix.
  RideDockingProvider._({
    required RideDockingFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'rideDockingProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$rideDockingHash();

  @override
  String toString() {
    return r'rideDockingProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<DockingHint?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  DockingHint? create(Ref ref) {
    final argument = this.argument as String;
    return rideDocking(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DockingHint? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DockingHint?>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is RideDockingProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$rideDockingHash() => r'd271dff315ceb3f0cdf4be00f15a6b3b9ef72703';

/// During a ride, the closest station and the closest one with a free dock,
/// from the last fix ([dockingHint]). Null without a fix.

final class RideDockingFamily extends $Family
    with $FunctionalFamilyOverride<DockingHint?, String> {
  RideDockingFamily._()
    : super(
        retry: null,
        name: r'rideDockingProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// During a ride, the closest station and the closest one with a free dock,
  /// from the last fix ([dockingHint]). Null without a fix.

  RideDockingProvider call(String contract) =>
      RideDockingProvider._(argument: contract, from: this);

  @override
  String toString() => r'rideDockingProvider';
}

/// Trust in what the map shows, for the banner (see [assessHealth]).

@ProviderFor(serviceHealth)
final serviceHealthProvider = ServiceHealthFamily._();

/// Trust in what the map shows, for the banner (see [assessHealth]).

final class ServiceHealthProvider
    extends $FunctionalProvider<ServiceHealth, ServiceHealth, ServiceHealth>
    with $Provider<ServiceHealth> {
  /// Trust in what the map shows, for the banner (see [assessHealth]).
  ServiceHealthProvider._({
    required ServiceHealthFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'serviceHealthProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$serviceHealthHash();

  @override
  String toString() {
    return r'serviceHealthProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<ServiceHealth> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ServiceHealth create(Ref ref) {
    final argument = this.argument as String;
    return serviceHealth(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ServiceHealth value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ServiceHealth>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is ServiceHealthProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$serviceHealthHash() => r'f4c6b32eb62016c0bc26153b0c18c3dfd7baadf3';

/// Trust in what the map shows, for the banner (see [assessHealth]).

final class ServiceHealthFamily extends $Family
    with $FunctionalFamilyOverride<ServiceHealth, String> {
  ServiceHealthFamily._()
    : super(
        retry: null,
        name: r'serviceHealthProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Trust in what the map shows, for the banner (see [assessHealth]).

  ServiceHealthProvider call(String contract) =>
      ServiceHealthProvider._(argument: contract, from: this);

  @override
  String toString() => r'serviceHealthProvider';
}

/// Whether a refresh of the map data is in flight.

@ProviderFor(mapRefreshing)
final mapRefreshingProvider = MapRefreshingFamily._();

/// Whether a refresh of the map data is in flight.

final class MapRefreshingProvider extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Whether a refresh of the map data is in flight.
  MapRefreshingProvider._({
    required MapRefreshingFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'mapRefreshingProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$mapRefreshingHash();

  @override
  String toString() {
    return r'mapRefreshingProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    final argument = this.argument as String;
    return mapRefreshing(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is MapRefreshingProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$mapRefreshingHash() => r'5d560496977bfec965237737d74103ca415698c6';

/// Whether a refresh of the map data is in flight.

final class MapRefreshingFamily extends $Family
    with $FunctionalFamilyOverride<bool, String> {
  MapRefreshingFamily._()
    : super(
        retry: null,
        name: r'mapRefreshingProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Whether a refresh of the map data is in flight.

  MapRefreshingProvider call(String contract) =>
      MapRefreshingProvider._(argument: contract, from: this);

  @override
  String toString() => r'mapRefreshingProvider';
}
