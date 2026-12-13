// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'stations.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Last catalogue saved on disk, shown at once on a cold start.

@ProviderFor(cachedCatalog)
final cachedCatalogProvider = CachedCatalogFamily._();

/// Last catalogue saved on disk, shown at once on a cold start.

final class CachedCatalogProvider
    extends
        $FunctionalProvider<AsyncValue<Catalog?>, Catalog?, FutureOr<Catalog?>>
    with $FutureModifier<Catalog?>, $FutureProvider<Catalog?> {
  /// Last catalogue saved on disk, shown at once on a cold start.
  CachedCatalogProvider._({
    required CachedCatalogFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'cachedCatalogProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$cachedCatalogHash();

  @override
  String toString() {
    return r'cachedCatalogProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<Catalog?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Catalog?> create(Ref ref) {
    final argument = this.argument as String;
    return cachedCatalog(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is CachedCatalogProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$cachedCatalogHash() => r'0f2689758353c9e9c798fff0c429e82d0f3586a4';

/// Last catalogue saved on disk, shown at once on a cold start.

final class CachedCatalogFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<Catalog?>, String> {
  CachedCatalogFamily._()
    : super(
        retry: null,
        name: r'cachedCatalogProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Last catalogue saved on disk, shown at once on a cold start.

  CachedCatalogProvider call(String contract) =>
      CachedCatalogProvider._(argument: contract, from: this);

  @override
  String toString() => r'cachedCatalogProvider';
}

/// Station catalogue (v4) from the network, refreshed while listened to.
///
/// Polling: a one-shot timer re-armed by each build invalidates the
/// provider. Requests never overlap, the previous value stays visible during
/// a refresh, and the timer stops while the provider is paused (screen
/// covered, tab inactive), with one fetch on resume (AGENTS.md, "Polling").
/// A failure re-arms the timer for [catalogRetry].

@ProviderFor(networkCatalog)
final networkCatalogProvider = NetworkCatalogFamily._();

/// Station catalogue (v4) from the network, refreshed while listened to.
///
/// Polling: a one-shot timer re-armed by each build invalidates the
/// provider. Requests never overlap, the previous value stays visible during
/// a refresh, and the timer stops while the provider is paused (screen
/// covered, tab inactive), with one fetch on resume (AGENTS.md, "Polling").
/// A failure re-arms the timer for [catalogRetry].

final class NetworkCatalogProvider
    extends $FunctionalProvider<AsyncValue<Catalog>, Catalog, FutureOr<Catalog>>
    with $FutureModifier<Catalog>, $FutureProvider<Catalog> {
  /// Station catalogue (v4) from the network, refreshed while listened to.
  ///
  /// Polling: a one-shot timer re-armed by each build invalidates the
  /// provider. Requests never overlap, the previous value stays visible during
  /// a refresh, and the timer stops while the provider is paused (screen
  /// covered, tab inactive), with one fetch on resume (AGENTS.md, "Polling").
  /// A failure re-arms the timer for [catalogRetry].
  NetworkCatalogProvider._({
    required NetworkCatalogFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'networkCatalogProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$networkCatalogHash();

  @override
  String toString() {
    return r'networkCatalogProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<Catalog> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Catalog> create(Ref ref) {
    final argument = this.argument as String;
    return networkCatalog(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is NetworkCatalogProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$networkCatalogHash() => r'd08102f740056ea038f2ffa4988ac5ef7d4a2b64';

/// Station catalogue (v4) from the network, refreshed while listened to.
///
/// Polling: a one-shot timer re-armed by each build invalidates the
/// provider. Requests never overlap, the previous value stays visible during
/// a refresh, and the timer stops while the provider is paused (screen
/// covered, tab inactive), with one fetch on resume (AGENTS.md, "Polling").
/// A failure re-arms the timer for [catalogRetry].

final class NetworkCatalogFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<Catalog>, String> {
  NetworkCatalogFamily._()
    : super(
        retry: null,
        name: r'networkCatalogProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Station catalogue (v4) from the network, refreshed while listened to.
  ///
  /// Polling: a one-shot timer re-armed by each build invalidates the
  /// provider. Requests never overlap, the previous value stays visible during
  /// a refresh, and the timer stops while the provider is paused (screen
  /// covered, tab inactive), with one fetch on resume (AGENTS.md, "Polling").
  /// A failure re-arms the timer for [catalogRetry].

  NetworkCatalogProvider call(String contract) =>
      NetworkCatalogProvider._(argument: contract, from: this);

  @override
  String toString() => r'networkCatalogProvider';
}

/// GBFS live counts, refreshed every [livePeriod] while listened to.

@ProviderFor(liveFeed)
final liveFeedProvider = LiveFeedFamily._();

/// GBFS live counts, refreshed every [livePeriod] while listened to.

final class LiveFeedProvider
    extends
        $FunctionalProvider<AsyncValue<LiveFeed>, LiveFeed, FutureOr<LiveFeed>>
    with $FutureModifier<LiveFeed>, $FutureProvider<LiveFeed> {
  /// GBFS live counts, refreshed every [livePeriod] while listened to.
  LiveFeedProvider._({
    required LiveFeedFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'liveFeedProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$liveFeedHash();

  @override
  String toString() {
    return r'liveFeedProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<LiveFeed> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<LiveFeed> create(Ref ref) {
    final argument = this.argument as String;
    return liveFeed(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is LiveFeedProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$liveFeedHash() => r'9793515659ac3c591a2dc3721ebfa0ba88901cba';

/// GBFS live counts, refreshed every [livePeriod] while listened to.

final class LiveFeedFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<LiveFeed>, String> {
  LiveFeedFamily._()
    : super(
        retry: null,
        name: r'liveFeedProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// GBFS live counts, refreshed every [livePeriod] while listened to.

  LiveFeedProvider call(String contract) =>
      LiveFeedProvider._(argument: contract, from: this);

  @override
  String toString() => r'liveFeedProvider';
}

/// Stations with a card payment terminal (GBFS station information). The
/// equipment changes rarely: one fetch per [terminalsPeriod], and a failure
/// is tried again after [catalogRetry]. Until it answers, the v4 flag alone
/// marks the terminals.

@ProviderFor(cardTerminals)
final cardTerminalsProvider = CardTerminalsFamily._();

/// Stations with a card payment terminal (GBFS station information). The
/// equipment changes rarely: one fetch per [terminalsPeriod], and a failure
/// is tried again after [catalogRetry]. Until it answers, the v4 flag alone
/// marks the terminals.

final class CardTerminalsProvider
    extends
        $FunctionalProvider<AsyncValue<Set<int>>, Set<int>, FutureOr<Set<int>>>
    with $FutureModifier<Set<int>>, $FutureProvider<Set<int>> {
  /// Stations with a card payment terminal (GBFS station information). The
  /// equipment changes rarely: one fetch per [terminalsPeriod], and a failure
  /// is tried again after [catalogRetry]. Until it answers, the v4 flag alone
  /// marks the terminals.
  CardTerminalsProvider._({
    required CardTerminalsFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'cardTerminalsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$cardTerminalsHash();

  @override
  String toString() {
    return r'cardTerminalsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<Set<int>> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Set<int>> create(Ref ref) {
    final argument = this.argument as String;
    return cardTerminals(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is CardTerminalsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$cardTerminalsHash() => r'fb26d8d1515b7c9cb1e6096202ae0e08a776c15d';

/// Stations with a card payment terminal (GBFS station information). The
/// equipment changes rarely: one fetch per [terminalsPeriod], and a failure
/// is tried again after [catalogRetry]. Until it answers, the v4 flag alone
/// marks the terminals.

final class CardTerminalsFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<Set<int>>, String> {
  CardTerminalsFamily._()
    : super(
        retry: null,
        name: r'cardTerminalsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Stations with a card payment terminal (GBFS station information). The
  /// equipment changes rarely: one fetch per [terminalsPeriod], and a failure
  /// is tried again after [catalogRetry]. Until it answers, the v4 flag alone
  /// marks the terminals.

  CardTerminalsProvider call(String contract) =>
      CardTerminalsProvider._(argument: contract, from: this);

  @override
  String toString() => r'cardTerminalsProvider';
}

/// The stations of [contract] as the map shows them (see [mergeStations]).

@ProviderFor(stations)
final stationsProvider = StationsFamily._();

/// The stations of [contract] as the map shows them (see [mergeStations]).

final class StationsProvider
    extends $FunctionalProvider<StationsView, StationsView, StationsView>
    with $Provider<StationsView> {
  /// The stations of [contract] as the map shows them (see [mergeStations]).
  StationsProvider._({
    required StationsFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'stationsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$stationsHash();

  @override
  String toString() {
    return r'stationsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<StationsView> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  StationsView create(Ref ref) {
    final argument = this.argument as String;
    return stations(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(StationsView value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<StationsView>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is StationsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$stationsHash() => r'996ae5ea0b806a36116e9f3ba7934c5606aaaf22';

/// The stations of [contract] as the map shows them (see [mergeStations]).

final class StationsFamily extends $Family
    with $FunctionalFamilyOverride<StationsView, String> {
  StationsFamily._()
    : super(
        retry: null,
        name: r'stationsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The stations of [contract] as the map shows them (see [mergeStations]).

  StationsProvider call(String contract) =>
      StationsProvider._(argument: contract, from: this);

  @override
  String toString() => r'stationsProvider';
}

/// Bikes docked at one station, refreshed every [bikesPeriod] while the
/// station sheet is open. The record key keeps the family argument a value.

@ProviderFor(stationBikes)
final stationBikesProvider = StationBikesFamily._();

/// Bikes docked at one station, refreshed every [bikesPeriod] while the
/// station sheet is open. The record key keeps the family argument a value.

final class StationBikesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Bike>>,
          List<Bike>,
          FutureOr<List<Bike>>
        >
    with $FutureModifier<List<Bike>>, $FutureProvider<List<Bike>> {
  /// Bikes docked at one station, refreshed every [bikesPeriod] while the
  /// station sheet is open. The record key keeps the family argument a value.
  StationBikesProvider._({
    required StationBikesFamily super.from,
    required ({String contract, int station}) super.argument,
  }) : super(
         retry: null,
         name: r'stationBikesProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$stationBikesHash();

  @override
  String toString() {
    return r'stationBikesProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<Bike>> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<List<Bike>> create(Ref ref) {
    final argument = this.argument as ({String contract, int station});
    return stationBikes(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is StationBikesProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$stationBikesHash() => r'ba6bff6767ae9b820d4870dedfb32b6f1cc775b0';

/// Bikes docked at one station, refreshed every [bikesPeriod] while the
/// station sheet is open. The record key keeps the family argument a value.

final class StationBikesFamily extends $Family
    with
        $FunctionalFamilyOverride<
          FutureOr<List<Bike>>,
          ({String contract, int station})
        > {
  StationBikesFamily._()
    : super(
        retry: null,
        name: r'stationBikesProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Bikes docked at one station, refreshed every [bikesPeriod] while the
  /// station sheet is open. The record key keeps the family argument a value.

  StationBikesProvider call(({String contract, int station}) key) =>
      StationBikesProvider._(argument: key, from: this);

  @override
  String toString() => r'stationBikesProvider';
}
