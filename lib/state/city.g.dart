// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'city.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Contracts from the disk cache, read once per run.
// keepAlive: read once, tiny.

@ProviderFor(cachedContracts)
final cachedContractsProvider = CachedContractsProvider._();

/// Contracts from the disk cache, read once per run.
// keepAlive: read once, tiny.

final class CachedContractsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Contract>?>,
          List<Contract>?,
          FutureOr<List<Contract>?>
        >
    with $FutureModifier<List<Contract>?>, $FutureProvider<List<Contract>?> {
  /// Contracts from the disk cache, read once per run.
  // keepAlive: read once, tiny.
  CachedContractsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'cachedContractsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$cachedContractsHash();

  @$internal
  @override
  $FutureProviderElement<List<Contract>?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<Contract>?> create(Ref ref) {
    return cachedContracts(ref);
  }
}

String _$cachedContractsHash() => r'9feb4b21a8fdaaebc36b44f005fb0baac8a00aee';

/// Contracts from the network, fetched once per run and cached on disk.
// keepAlive: the list changes a few times a year; one fetch per run.

@ProviderFor(networkContracts)
final networkContractsProvider = NetworkContractsProvider._();

/// Contracts from the network, fetched once per run and cached on disk.
// keepAlive: the list changes a few times a year; one fetch per run.

final class NetworkContractsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Contract>>,
          List<Contract>,
          FutureOr<List<Contract>>
        >
    with $FutureModifier<List<Contract>>, $FutureProvider<List<Contract>> {
  /// Contracts from the network, fetched once per run and cached on disk.
  // keepAlive: the list changes a few times a year; one fetch per run.
  NetworkContractsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'networkContractsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$networkContractsHash();

  @$internal
  @override
  $FutureProviderElement<List<Contract>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<Contract>> create(Ref ref) {
    return networkContracts(ref);
  }
}

String _$networkContractsHash() => r'50e8c513dd1e305b95c5fbd23b238f0b68eafc70';

/// Every public contract, from the network when it answered, else from the
/// cache. Null while neither is available yet.

@ProviderFor(contracts)
final contractsProvider = ContractsProvider._();

/// Every public contract, from the network when it answered, else from the
/// cache. Null while neither is available yet.

final class ContractsProvider
    extends
        $FunctionalProvider<List<Contract>?, List<Contract>?, List<Contract>?>
    with $Provider<List<Contract>?> {
  /// Every public contract, from the network when it answered, else from the
  /// cache. Null while neither is available yet.
  ContractsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'contractsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$contractsHash();

  @$internal
  @override
  $ProviderElement<List<Contract>?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  List<Contract>? create(Ref ref) {
    return contracts(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<Contract>? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<Contract>?>(value),
    );
  }
}

String _$contractsHash() => r'065822b264f7cc7da89f08426e7e9a4972b1ab88';

/// The city the user chose (or last used). Null before the first choice.
// keepAlive: app-wide preference.

@ProviderFor(CityChoice)
final cityChoiceProvider = CityChoiceProvider._();

/// The city the user chose (or last used). Null before the first choice.
// keepAlive: app-wide preference.
final class CityChoiceProvider extends $NotifierProvider<CityChoice, String?> {
  /// The city the user chose (or last used). Null before the first choice.
  // keepAlive: app-wide preference.
  CityChoiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'cityChoiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$cityChoiceHash();

  @$internal
  @override
  CityChoice create() => CityChoice();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String?>(value),
    );
  }
}

String _$cityChoiceHash() => r'7fb9d4535fd9956ccc68102b15e07c7836f57a18';

/// The city the user chose (or last used). Null before the first choice.
// keepAlive: app-wide preference.

abstract class _$CityChoice extends $Notifier<String?> {
  String? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<String?, String?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<String?, String?>,
              String?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The contract whose details are known, for the chosen city.

@ProviderFor(currentContract)
final currentContractProvider = CurrentContractProvider._();

/// The contract whose details are known, for the chosen city.

final class CurrentContractProvider
    extends $FunctionalProvider<Contract?, Contract?, Contract?>
    with $Provider<Contract?> {
  /// The contract whose details are known, for the chosen city.
  CurrentContractProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'currentContractProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$currentContractHash();

  @$internal
  @override
  $ProviderElement<Contract?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Contract? create(Ref ref) {
    return currentContract(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Contract? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Contract?>(value),
    );
  }
}

String _$currentContractHash() => r'a73c364e12b28d10f56039c2bf8514c76b5a020c';
