// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'activity.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The trip history saved by the last run, shown before the network
/// answers. Null when signed out or when nothing was saved for this account.

@ProviderFor(cachedTrips)
final cachedTripsProvider = CachedTripsProvider._();

/// The trip history saved by the last run, shown before the network
/// answers. Null when signed out or when nothing was saved for this account.

final class CachedTripsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Trip>?>,
          List<Trip>?,
          FutureOr<List<Trip>?>
        >
    with $FutureModifier<List<Trip>?>, $FutureProvider<List<Trip>?> {
  /// The trip history saved by the last run, shown before the network
  /// answers. Null when signed out or when nothing was saved for this account.
  CachedTripsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'cachedTripsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$cachedTripsHash();

  @$internal
  @override
  $FutureProviderElement<List<Trip>?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<Trip>?> create(Ref ref) {
    return cachedTrips(ref);
  }
}

String _$cachedTripsHash() => r'0b0a65e7b299257a46b6de4872fbcda0a514ecd3';

/// The trip history from the network, page by page (`loadMore`). Each page
/// is merged into the disk copy, which keeps the stations of trips the
/// API later strips (docs/api.md §6.3).

@ProviderFor(TripHistoryPages)
final tripHistoryPagesProvider = TripHistoryPagesProvider._();

/// The trip history from the network, page by page (`loadMore`). Each page
/// is merged into the disk copy, which keeps the stations of trips the
/// API later strips (docs/api.md §6.3).
final class TripHistoryPagesProvider
    extends $AsyncNotifierProvider<TripHistoryPages, TripPages?> {
  /// The trip history from the network, page by page (`loadMore`). Each page
  /// is merged into the disk copy, which keeps the stations of trips the
  /// API later strips (docs/api.md §6.3).
  TripHistoryPagesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'tripHistoryPagesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$tripHistoryPagesHash();

  @$internal
  @override
  TripHistoryPages create() => TripHistoryPages();
}

String _$tripHistoryPagesHash() => r'5fee661e1be6f35ab53e8d7b5f285810e4de25d5';

/// The trip history from the network, page by page (`loadMore`). Each page
/// is merged into the disk copy, which keeps the stations of trips the
/// API later strips (docs/api.md §6.3).

abstract class _$TripHistoryPages extends $AsyncNotifier<TripPages?> {
  FutureOr<TripPages?> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<TripPages?>, TripPages?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<TripPages?>, TripPages?>,
              AsyncValue<TripPages?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The "à régler" card: null when nothing is due or signed out.

@ProviderFor(activityDue)
final activityDueProvider = ActivityDueProvider._();

/// The "à régler" card: null when nothing is due or signed out.

final class ActivityDueProvider
    extends $FunctionalProvider<DueSummary?, DueSummary?, DueSummary?>
    with $Provider<DueSummary?> {
  /// The "à régler" card: null when nothing is due or signed out.
  ActivityDueProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'activityDueProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$activityDueHash();

  @$internal
  @override
  $ProviderElement<DueSummary?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  DueSummary? create(Ref ref) {
    return activityDue(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DueSummary? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DueSummary?>(value),
    );
  }
}

String _$activityDueHash() => r'c240abef35898c2865ca420c35c385e9a829cc2d';

/// Null when signed out.

@ProviderFor(tripsView)
final tripsViewProvider = TripsViewProvider._();

/// Null when signed out.

final class TripsViewProvider
    extends $FunctionalProvider<TripsView?, TripsView?, TripsView?>
    with $Provider<TripsView?> {
  /// Null when signed out.
  TripsViewProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'tripsViewProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$tripsViewHash();

  @$internal
  @override
  $ProviderElement<TripsView?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  TripsView? create(Ref ref) {
    return tripsView(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TripsView? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TripsView?>(value),
    );
  }
}

String _$tripsViewHash() => r'2f25ba486f3ebcc9c1e7f6ab60cf88e70a5ac1a1';

/// The trip sales (`GET /sales?infoType=TRIP`): payment state and station
/// names of the billed trips (docs/api.md §5.8, §6.6).

@ProviderFor(tripSales)
final tripSalesProvider = TripSalesProvider._();

/// The trip sales (`GET /sales?infoType=TRIP`): payment state and station
/// names of the billed trips (docs/api.md §5.8, §6.6).

final class TripSalesProvider
    extends
        $FunctionalProvider<
          AsyncValue<TripSales>,
          TripSales,
          FutureOr<TripSales>
        >
    with $FutureModifier<TripSales>, $FutureProvider<TripSales> {
  /// The trip sales (`GET /sales?infoType=TRIP`): payment state and station
  /// names of the billed trips (docs/api.md §5.8, §6.6).
  TripSalesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'tripSalesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$tripSalesHash();

  @$internal
  @override
  $FutureProviderElement<TripSales> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<TripSales> create(Ref ref) {
    return tripSales(ref);
  }
}

String _$tripSalesHash() => r'694afa96ad7200cff08cab1823b7ac448d0b2f27';

/// Card charges, newest first; empty when signed out.

@ProviderFor(accountTransactions)
final accountTransactionsProvider = AccountTransactionsProvider._();

/// Card charges, newest first; empty when signed out.

final class AccountTransactionsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Transaction>>,
          List<Transaction>,
          FutureOr<List<Transaction>>
        >
    with
        $FutureModifier<List<Transaction>>,
        $FutureProvider<List<Transaction>> {
  /// Card charges, newest first; empty when signed out.
  AccountTransactionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'accountTransactionsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$accountTransactionsHash();

  @$internal
  @override
  $FutureProviderElement<List<Transaction>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<Transaction>> create(Ref ref) {
    return accountTransactions(ref);
  }
}

String _$accountTransactionsHash() =>
    r'a12ded3eb89c147eda9a5164e553267e7f0d6ecb';

/// Paid subscription periods whose receipt can be downloaded.

@ProviderFor(periodReceiptList)
final periodReceiptListProvider = PeriodReceiptListProvider._();

/// Paid subscription periods whose receipt can be downloaded.

final class PeriodReceiptListProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<ReceiptRef>>,
          List<ReceiptRef>,
          FutureOr<List<ReceiptRef>>
        >
    with $FutureModifier<List<ReceiptRef>>, $FutureProvider<List<ReceiptRef>> {
  /// Paid subscription periods whose receipt can be downloaded.
  PeriodReceiptListProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'periodReceiptListProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$periodReceiptListHash();

  @$internal
  @override
  $FutureProviderElement<List<ReceiptRef>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<ReceiptRef>> create(Ref ref) {
    return periodReceiptList(ref);
  }
}

String _$periodReceiptListHash() => r'37ec3e13a1f248a75e5e52e86f4c0170629f51d2';

/// Stations of the last catalogue saved by the map, by number: names and
/// positions for the trips. Read from disk only, no network.

@ProviderFor(stationIndex)
final stationIndexProvider = StationIndexFamily._();

/// Stations of the last catalogue saved by the map, by number: names and
/// positions for the trips. Read from disk only, no network.

final class StationIndexProvider
    extends
        $FunctionalProvider<
          AsyncValue<Map<int, Station>>,
          Map<int, Station>,
          FutureOr<Map<int, Station>>
        >
    with
        $FutureModifier<Map<int, Station>>,
        $FutureProvider<Map<int, Station>> {
  /// Stations of the last catalogue saved by the map, by number: names and
  /// positions for the trips. Read from disk only, no network.
  StationIndexProvider._({
    required StationIndexFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'stationIndexProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$stationIndexHash();

  @override
  String toString() {
    return r'stationIndexProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<Map<int, Station>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<Map<int, Station>> create(Ref ref) {
    final argument = this.argument as String;
    return stationIndex(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is StationIndexProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$stationIndexHash() => r'd18270f4f1c7507e482e324e20159a34073a0e31';

/// Stations of the last catalogue saved by the map, by number: names and
/// positions for the trips. Read from disk only, no network.

final class StationIndexFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<Map<int, Station>>, String> {
  StationIndexFamily._()
    : super(
        retry: null,
        name: r'stationIndexProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Stations of the last catalogue saved by the map, by number: names and
  /// positions for the trips. Read from disk only, no network.

  StationIndexProvider call(String contract) =>
      StationIndexProvider._(argument: contract, from: this);

  @override
  String toString() => r'stationIndexProvider';
}

/// Downloads of bills and receipts in flight, by id, so that a row shows a
/// spinner and a second tap does nothing.

@ProviderFor(DocumentDownloads)
final documentDownloadsProvider = DocumentDownloadsProvider._();

/// Downloads of bills and receipts in flight, by id, so that a row shows a
/// spinner and a second tap does nothing.
final class DocumentDownloadsProvider
    extends $NotifierProvider<DocumentDownloads, Set<String>> {
  /// Downloads of bills and receipts in flight, by id, so that a row shows a
  /// spinner and a second tap does nothing.
  DocumentDownloadsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'documentDownloadsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$documentDownloadsHash();

  @$internal
  @override
  DocumentDownloads create() => DocumentDownloads();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Set<String> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Set<String>>(value),
    );
  }
}

String _$documentDownloadsHash() => r'02a849729d6f06b0e17d7446d0c267603cef6919';

/// Downloads of bills and receipts in flight, by id, so that a row shows a
/// spinner and a second tap does nothing.

abstract class _$DocumentDownloads extends $Notifier<Set<String>> {
  Set<String> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<Set<String>, Set<String>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Set<String>, Set<String>>,
              Set<String>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The statistics of one window. [key] names the window by its period and
/// any instant inside it.

@ProviderFor(statsSummary)
final statsSummaryProvider = StatsSummaryFamily._();

/// The statistics of one window. [key] names the window by its period and
/// any instant inside it.

final class StatsSummaryProvider
    extends
        $FunctionalProvider<
          AsyncValue<StatsSummary?>,
          StatsSummary?,
          FutureOr<StatsSummary?>
        >
    with $FutureModifier<StatsSummary?>, $FutureProvider<StatsSummary?> {
  /// The statistics of one window. [key] names the window by its period and
  /// any instant inside it.
  StatsSummaryProvider._({
    required StatsSummaryFamily super.from,
    required ({DateTime at, StatsPeriod period}) super.argument,
  }) : super(
         retry: null,
         name: r'statsSummaryProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$statsSummaryHash();

  @override
  String toString() {
    return r'statsSummaryProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<StatsSummary?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<StatsSummary?> create(Ref ref) {
    final argument = this.argument as ({DateTime at, StatsPeriod period});
    return statsSummary(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is StatsSummaryProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$statsSummaryHash() => r'07b2b517f209fcf7ce05e8bd055fb1d9a0c00203';

/// The statistics of one window. [key] names the window by its period and
/// any instant inside it.

final class StatsSummaryFamily extends $Family
    with
        $FunctionalFamilyOverride<
          FutureOr<StatsSummary?>,
          ({DateTime at, StatsPeriod period})
        > {
  StatsSummaryFamily._()
    : super(
        retry: null,
        name: r'statsSummaryProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The statistics of one window. [key] names the window by its period and
  /// any instant inside it.

  StatsSummaryProvider call(({DateTime at, StatsPeriod period}) key) =>
      StatsSummaryProvider._(argument: key, from: this);

  @override
  String toString() => r'statsSummaryProvider';
}

/// The straight-line distance of the window's trips in the local history,
/// with the station positions of the map's last catalogue. Null while
/// either is missing.

@ProviderFor(statsDistance)
final statsDistanceProvider = StatsDistanceFamily._();

/// The straight-line distance of the window's trips in the local history,
/// with the station positions of the map's last catalogue. Null while
/// either is missing.

final class StatsDistanceProvider
    extends $FunctionalProvider<StraightLine?, StraightLine?, StraightLine?>
    with $Provider<StraightLine?> {
  /// The straight-line distance of the window's trips in the local history,
  /// with the station positions of the map's last catalogue. Null while
  /// either is missing.
  StatsDistanceProvider._({
    required StatsDistanceFamily super.from,
    required ({DateTime at, StatsPeriod period}) super.argument,
  }) : super(
         retry: null,
         name: r'statsDistanceProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$statsDistanceHash();

  @override
  String toString() {
    return r'statsDistanceProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<StraightLine?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  StraightLine? create(Ref ref) {
    final argument = this.argument as ({DateTime at, StatsPeriod period});
    return statsDistance(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(StraightLine? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<StraightLine?>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is StatsDistanceProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$statsDistanceHash() => r'd9991b59fd6524ab4f1fb97fff67c47647038a00';

/// The straight-line distance of the window's trips in the local history,
/// with the station positions of the map's last catalogue. Null while
/// either is missing.

final class StatsDistanceFamily extends $Family
    with
        $FunctionalFamilyOverride<
          StraightLine?,
          ({DateTime at, StatsPeriod period})
        > {
  StatsDistanceFamily._()
    : super(
        retry: null,
        name: r'statsDistanceProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The straight-line distance of the window's trips in the local history,
  /// with the station positions of the map's last catalogue. Null while
  /// either is missing.

  StatsDistanceProvider call(({DateTime at, StatsPeriod period}) key) =>
      StatsDistanceProvider._(argument: key, from: this);

  @override
  String toString() => r'statsDistanceProvider';
}

/// Clears the cached trip history of a city once its session ends, whichever
/// city is on screen; the other cities keep theirs. Kept alive from the
/// first activity screen so that it sees the sign-out. Once the stored
/// sessions are read, signed in nowhere, it also clears every history left
/// by a session that ended in another run.
// keepAlive: must outlive the screens to observe the sign-out.

@ProviderFor(activityCacheJanitor)
final activityCacheJanitorProvider = ActivityCacheJanitorProvider._();

/// Clears the cached trip history of a city once its session ends, whichever
/// city is on screen; the other cities keep theirs. Kept alive from the
/// first activity screen so that it sees the sign-out. Once the stored
/// sessions are read, signed in nowhere, it also clears every history left
/// by a session that ended in another run.
// keepAlive: must outlive the screens to observe the sign-out.

final class ActivityCacheJanitorProvider
    extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Clears the cached trip history of a city once its session ends, whichever
  /// city is on screen; the other cities keep theirs. Kept alive from the
  /// first activity screen so that it sees the sign-out. Once the stored
  /// sessions are read, signed in nowhere, it also clears every history left
  /// by a session that ended in another run.
  // keepAlive: must outlive the screens to observe the sign-out.
  ActivityCacheJanitorProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'activityCacheJanitorProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$activityCacheJanitorHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return activityCacheJanitor(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$activityCacheJanitorHash() =>
    r'9afecc46351fd3b801f33aa5890c5117d2bf6f29';
