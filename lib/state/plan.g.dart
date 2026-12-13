// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'plan.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The trip in progress from the planner, shared by the planner (writes it)
/// and the ride screens (read it, may move the arrival). Kept in memory for
/// the session only.
// keepAlive: survives the navigation between the planner and the ride.

@ProviderFor(ActivePlanController)
final activePlanControllerProvider = ActivePlanControllerProvider._();

/// The trip in progress from the planner, shared by the planner (writes it)
/// and the ride screens (read it, may move the arrival). Kept in memory for
/// the session only.
// keepAlive: survives the navigation between the planner and the ride.
final class ActivePlanControllerProvider
    extends $NotifierProvider<ActivePlanController, ActivePlan?> {
  /// The trip in progress from the planner, shared by the planner (writes it)
  /// and the ride screens (read it, may move the arrival). Kept in memory for
  /// the session only.
  // keepAlive: survives the navigation between the planner and the ride.
  ActivePlanControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'activePlanControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$activePlanControllerHash();

  @$internal
  @override
  ActivePlanController create() => ActivePlanController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ActivePlan? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ActivePlan?>(value),
    );
  }
}

String _$activePlanControllerHash() =>
    r'24f9599bb4f0e2a6bc0f2230f2ddb11ce53aeba8';

/// The trip in progress from the planner, shared by the planner (writes it)
/// and the ride screens (read it, may move the arrival). Kept in memory for
/// the session only.
// keepAlive: survives the navigation between the planner and the ride.

abstract class _$ActivePlanController extends $Notifier<ActivePlan?> {
  ActivePlan? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<ActivePlan?, ActivePlan?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ActivePlan?, ActivePlan?>,
              ActivePlan?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
