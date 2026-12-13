// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'account_home.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The subscription in force for the signed-in account
/// ([currentSubscription]), with its offer's title: two requests,
/// `GET .../subscriptions` (current ones) and `GET /offers/{id}`. Null
/// when signed out or without a current subscription.

@ProviderFor(currentPlan)
final currentPlanProvider = CurrentPlanProvider._();

/// The subscription in force for the signed-in account
/// ([currentSubscription]), with its offer's title: two requests,
/// `GET .../subscriptions` (current ones) and `GET /offers/{id}`. Null
/// when signed out or without a current subscription.

final class CurrentPlanProvider
    extends
        $FunctionalProvider<
          AsyncValue<CurrentPlan?>,
          CurrentPlan?,
          FutureOr<CurrentPlan?>
        >
    with $FutureModifier<CurrentPlan?>, $FutureProvider<CurrentPlan?> {
  /// The subscription in force for the signed-in account
  /// ([currentSubscription]), with its offer's title: two requests,
  /// `GET .../subscriptions` (current ones) and `GET /offers/{id}`. Null
  /// when signed out or without a current subscription.
  CurrentPlanProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'currentPlanProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$currentPlanHash();

  @$internal
  @override
  $FutureProviderElement<CurrentPlan?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<CurrentPlan?> create(Ref ref) {
    return currentPlan(ref);
  }
}

String _$currentPlanHash() => r'ca0b81725fc537d1320d7a84fbf2e4656daaafe2';
