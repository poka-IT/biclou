// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'account_rewards.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The loyalty programme of [contract] (`GET /rewards/configurations`):
/// what earns points and what they buy.

@ProviderFor(rewardsProgram)
final rewardsProgramProvider = RewardsProgramFamily._();

/// The loyalty programme of [contract] (`GET /rewards/configurations`):
/// what earns points and what they buy.

final class RewardsProgramProvider
    extends
        $FunctionalProvider<
          AsyncValue<RewardsConfiguration>,
          RewardsConfiguration,
          FutureOr<RewardsConfiguration>
        >
    with
        $FutureModifier<RewardsConfiguration>,
        $FutureProvider<RewardsConfiguration> {
  /// The loyalty programme of [contract] (`GET /rewards/configurations`):
  /// what earns points and what they buy.
  RewardsProgramProvider._({
    required RewardsProgramFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'rewardsProgramProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$rewardsProgramHash();

  @override
  String toString() {
    return r'rewardsProgramProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<RewardsConfiguration> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<RewardsConfiguration> create(Ref ref) {
    final argument = this.argument as String;
    return rewardsProgram(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is RewardsProgramProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$rewardsProgramHash() => r'4ff9b3afed337b7d8fdb8096322cfbed37a3276c';

/// The loyalty programme of [contract] (`GET /rewards/configurations`):
/// what earns points and what they buy.

final class RewardsProgramFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<RewardsConfiguration>, String> {
  RewardsProgramFamily._()
    : super(
        retry: null,
        name: r'rewardsProgramProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The loyalty programme of [contract] (`GET /rewards/configurations`):
  /// what earns points and what they buy.

  RewardsProgramProvider call(String contract) =>
      RewardsProgramProvider._(argument: contract, from: this);

  @override
  String toString() => r'rewardsProgramProvider';
}

/// The points balance of the signed-in account, null when signed out, and
/// the two writes that change it.

@ProviderFor(RewardsBalanceController)
final rewardsBalanceControllerProvider = RewardsBalanceControllerProvider._();

/// The points balance of the signed-in account, null when signed out, and
/// the two writes that change it.
final class RewardsBalanceControllerProvider
    extends $AsyncNotifierProvider<RewardsBalanceController, RewardsBalance?> {
  /// The points balance of the signed-in account, null when signed out, and
  /// the two writes that change it.
  RewardsBalanceControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'rewardsBalanceControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$rewardsBalanceControllerHash();

  @$internal
  @override
  RewardsBalanceController create() => RewardsBalanceController();
}

String _$rewardsBalanceControllerHash() =>
    r'724ee575cf0d8af3c52db7ee6f110a2c2915ea56';

/// The points balance of the signed-in account, null when signed out, and
/// the two writes that change it.

abstract class _$RewardsBalanceController
    extends $AsyncNotifier<RewardsBalance?> {
  FutureOr<RewardsBalance?> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<RewardsBalance?>, RewardsBalance?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<RewardsBalance?>, RewardsBalance?>,
              AsyncValue<RewardsBalance?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The points history of the signed-in account, page by page (200
/// movements a page, docs/api.md §5.9). Null when signed out.

@ProviderFor(RewardsHistory)
final rewardsHistoryProvider = RewardsHistoryProvider._();

/// The points history of the signed-in account, page by page (200
/// movements a page, docs/api.md §5.9). Null when signed out.
final class RewardsHistoryProvider
    extends $AsyncNotifierProvider<RewardsHistory, RewardsHistoryPage?> {
  /// The points history of the signed-in account, page by page (200
  /// movements a page, docs/api.md §5.9). Null when signed out.
  RewardsHistoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'rewardsHistoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$rewardsHistoryHash();

  @$internal
  @override
  RewardsHistory create() => RewardsHistory();
}

String _$rewardsHistoryHash() => r'e0b115698d25d93312e9f4fdfcb8a4a3e50e35ba';

/// The points history of the signed-in account, page by page (200
/// movements a page, docs/api.md §5.9). Null when signed out.

abstract class _$RewardsHistory extends $AsyncNotifier<RewardsHistoryPage?> {
  FutureOr<RewardsHistoryPage?> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<RewardsHistoryPage?>, RewardsHistoryPage?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<RewardsHistoryPage?>, RewardsHistoryPage?>,
              AsyncValue<RewardsHistoryPage?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
