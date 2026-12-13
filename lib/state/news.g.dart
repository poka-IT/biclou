// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'news.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Station events of [contract] (closings, works), `GET /events`, one page
/// of 100 like the official app. Polled like the stations (AGENTS.md).

@ProviderFor(stationEvents)
final stationEventsProvider = StationEventsFamily._();

/// Station events of [contract] (closings, works), `GET /events`, one page
/// of 100 like the official app. Polled like the stations (AGENTS.md).

final class StationEventsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<ContractEvent>>,
          List<ContractEvent>,
          FutureOr<List<ContractEvent>>
        >
    with
        $FutureModifier<List<ContractEvent>>,
        $FutureProvider<List<ContractEvent>> {
  /// Station events of [contract] (closings, works), `GET /events`, one page
  /// of 100 like the official app. Polled like the stations (AGENTS.md).
  StationEventsProvider._({
    required StationEventsFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'stationEventsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$stationEventsHash();

  @override
  String toString() {
    return r'stationEventsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<ContractEvent>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<ContractEvent>> create(Ref ref) {
    final argument = this.argument as String;
    return stationEvents(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is StationEventsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$stationEventsHash() => r'f95540f2f2f2d33bafd139ffa04965b768b8a957';

/// Station events of [contract] (closings, works), `GET /events`, one page
/// of 100 like the official app. Polled like the stations (AGENTS.md).

final class StationEventsFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<ContractEvent>>, String> {
  StationEventsFamily._()
    : super(
        retry: null,
        name: r'stationEventsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Station events of [contract] (closings, works), `GET /events`, one page
  /// of 100 like the official app. Polled like the stations (AGENTS.md).

  StationEventsProvider call(String contract) =>
      StationEventsProvider._(argument: contract, from: this);

  @override
  String toString() => r'stationEventsProvider';
}

/// The events sorted for the news screen, with the stations' map names.

@ProviderFor(closings)
final closingsProvider = ClosingsFamily._();

/// The events sorted for the news screen, with the stations' map names.

final class ClosingsProvider
    extends
        $FunctionalProvider<AsyncValue<Closings>, Closings, FutureOr<Closings>>
    with $FutureModifier<Closings>, $FutureProvider<Closings> {
  /// The events sorted for the news screen, with the stations' map names.
  ClosingsProvider._({
    required ClosingsFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'closingsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$closingsHash();

  @override
  String toString() {
    return r'closingsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<Closings> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Closings> create(Ref ref) {
    final argument = this.argument as String;
    return closings(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ClosingsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$closingsHash() => r'757fdc1fb27d24c31efa47b5e69629ad5e21bd0c';

/// The events sorted for the news screen, with the stations' map names.

final class ClosingsFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<Closings>, String> {
  ClosingsFamily._()
    : super(
        retry: null,
        name: r'closingsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The events sorted for the news screen, with the stations' map names.

  ClosingsProvider call(String contract) =>
      ClosingsProvider._(argument: contract, from: this);

  @override
  String toString() => r'closingsProvider';
}

/// Closings in force, for a badge on the map's bell. Zero while unknown.

@ProviderFor(activeClosingsCount)
final activeClosingsCountProvider = ActiveClosingsCountFamily._();

/// Closings in force, for a badge on the map's bell. Zero while unknown.

final class ActiveClosingsCountProvider
    extends $FunctionalProvider<int, int, int>
    with $Provider<int> {
  /// Closings in force, for a badge on the map's bell. Zero while unknown.
  ActiveClosingsCountProvider._({
    required ActiveClosingsCountFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'activeClosingsCountProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$activeClosingsCountHash();

  @override
  String toString() {
    return r'activeClosingsCountProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<int> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  int create(Ref ref) {
    final argument = this.argument as String;
    return activeClosingsCount(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is ActiveClosingsCountProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$activeClosingsCountHash() =>
    r'ed7cff6380464c75cb6df17d3238daf986987840';

/// Closings in force, for a badge on the map's bell. Zero while unknown.

final class ActiveClosingsCountFamily extends $Family
    with $FunctionalFamilyOverride<int, String> {
  ActiveClosingsCountFamily._()
    : super(
        retry: null,
        name: r'activeClosingsCountProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Closings in force, for a badge on the map's bell. Zero while unknown.

  ActiveClosingsCountProvider call(String contract) =>
      ActiveClosingsCountProvider._(argument: contract, from: this);

  @override
  String toString() => r'activeClosingsCountProvider';
}

/// The contract's news feed (RSS). Read only when the contract enables it
/// (`Contract.newsEnabled`).

@ProviderFor(newsFeed)
final newsFeedProvider = NewsFeedFamily._();

/// The contract's news feed (RSS). Read only when the contract enables it
/// (`Contract.newsEnabled`).

final class NewsFeedProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<NewsItem>>,
          List<NewsItem>,
          FutureOr<List<NewsItem>>
        >
    with $FutureModifier<List<NewsItem>>, $FutureProvider<List<NewsItem>> {
  /// The contract's news feed (RSS). Read only when the contract enables it
  /// (`Contract.newsEnabled`).
  NewsFeedProvider._({
    required NewsFeedFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'newsFeedProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$newsFeedHash();

  @override
  String toString() {
    return r'newsFeedProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<NewsItem>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<NewsItem>> create(Ref ref) {
    final argument = this.argument as String;
    return newsFeed(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is NewsFeedProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$newsFeedHash() => r'67d72a717bfa9824a93e9ce732b46ed5ce7ea5d1';

/// The contract's news feed (RSS). Read only when the contract enables it
/// (`Contract.newsEnabled`).

final class NewsFeedFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<NewsItem>>, String> {
  NewsFeedFamily._()
    : super(
        retry: null,
        name: r'newsFeedProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The contract's news feed (RSS). Read only when the contract enables it
  /// (`Contract.newsEnabled`).

  NewsFeedProvider call(String contract) =>
      NewsFeedProvider._(argument: contract, from: this);

  @override
  String toString() => r'newsFeedProvider';
}
