// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'screen_wake.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Whether the screen stays on during a ride (Préférences). On by default:
/// the map is the rider's guide to a free dock.
// keepAlive: a user preference kept across screens.

@ProviderFor(RideScreenOnChoice)
final rideScreenOnChoiceProvider = RideScreenOnChoiceProvider._();

/// Whether the screen stays on during a ride (Préférences). On by default:
/// the map is the rider's guide to a free dock.
// keepAlive: a user preference kept across screens.
final class RideScreenOnChoiceProvider
    extends $NotifierProvider<RideScreenOnChoice, bool> {
  /// Whether the screen stays on during a ride (Préférences). On by default:
  /// the map is the rider's guide to a free dock.
  // keepAlive: a user preference kept across screens.
  RideScreenOnChoiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'rideScreenOnChoiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$rideScreenOnChoiceHash();

  @$internal
  @override
  RideScreenOnChoice create() => RideScreenOnChoice();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$rideScreenOnChoiceHash() =>
    r'656c19c0596e158000f07779c727bf170013b01a';

/// Whether the screen stays on during a ride (Préférences). On by default:
/// the map is the rider's guide to a free dock.
// keepAlive: a user preference kept across screens.

abstract class _$RideScreenOnChoice extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// How many visible screens want the screen on (the map in ride mode, the
/// ride screen). The wake lock is taken by the first and let go by the
/// last, so that two screens never undo each other.
// keepAlive: mirrors a process-wide platform state.

@ProviderFor(ScreenWakeHolds)
final screenWakeHoldsProvider = ScreenWakeHoldsProvider._();

/// How many visible screens want the screen on (the map in ride mode, the
/// ride screen). The wake lock is taken by the first and let go by the
/// last, so that two screens never undo each other.
// keepAlive: mirrors a process-wide platform state.
final class ScreenWakeHoldsProvider
    extends $NotifierProvider<ScreenWakeHolds, int> {
  /// How many visible screens want the screen on (the map in ride mode, the
  /// ride screen). The wake lock is taken by the first and let go by the
  /// last, so that two screens never undo each other.
  // keepAlive: mirrors a process-wide platform state.
  ScreenWakeHoldsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'screenWakeHoldsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$screenWakeHoldsHash();

  @$internal
  @override
  ScreenWakeHolds create() => ScreenWakeHolds();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$screenWakeHoldsHash() => r'3f096961e1c5b28784ff32831d22d57299e3f277';

/// How many visible screens want the screen on (the map in ride mode, the
/// ride screen). The wake lock is taken by the first and let go by the
/// last, so that two screens never undo each other.
// keepAlive: mirrors a process-wide platform state.

abstract class _$ScreenWakeHolds extends $Notifier<int> {
  int build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<int, int>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<int, int>,
              int,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
