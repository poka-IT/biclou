import 'dart:async';
import 'dart:typed_data';

import 'package:latlong2/latlong.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../core/error/failure.dart';
import '../core/log/log.dart';
import '../data/account/account_api.dart';
import '../data/account/models/common.dart';
import '../data/account/models/payment.dart';
import '../data/account/models/stats.dart';
import '../data/account/models/trip.dart';
import '../data/cache/disk_cache.dart';
import '../data/stations/station.dart';
import '../domain/activity.dart';
import '../domain/stats.dart';
import 'account.dart';
import 'offers.dart';
import 'services.dart';
import 'session.dart';
import 'stations.dart';

part 'activity.g.dart';

// State of the activity tab (trips, invoices) and of the statistics. The
// rules (charges, days, history merge, invoices, stats) are pure functions
// of lib/domain/activity.dart and lib/domain/stats.dart.

/// Trips per page of `GET /trips`.
const tripPageSize = 50;

/// Disk cache key of the trip history of [contract]. One entry per city,
/// so that each signed-in city keeps its own, with the account id inside
/// (`encodeTripCache`): another account never reads it.
String tripCacheKey(String contract) => '$legacyTripCacheKey.$contract';

/// The single entry of the versions signed in to one city at a time. Read
/// while the city has no entry of its own (the account id decides whose it
/// is), removed once that city saves its own.
const legacyTripCacheKey = 'activity.trips';

/// The history saved for [accountId] in [contract], else in the entry of
/// the previous version; null when neither is this account's.
Future<List<Trip>?> _readTripCache(DiskCache cache, String contract, String accountId) async =>
    decodeTripCache((await cache.read(tripCacheKey(contract)))?.value, accountId: accountId) ??
    decodeTripCache((await cache.read(legacyTripCacheKey))?.value, accountId: accountId);

/// The trip history saved by the last run, shown before the network
/// answers. Null when signed out or when nothing was saved for this account.
@riverpod
Future<List<Trip>?> cachedTrips(Ref ref) async {
  final key = ref.watch(accountKeyProvider);
  if (key == null) return null;
  return _readTripCache(ref.watch(diskCacheProvider), key.contract, key.accountId);
}

/// The pages of `GET /trips` loaded so far.
final class TripPages {
  const TripPages({
    required this.trips,
    required this.nextPage,
    required this.reachedEnd,
    this.loadingMore = false,
    this.moreError,
  });

  final List<Trip> trips;
  final int nextPage;
  final bool reachedEnd;
  final bool loadingMore;
  final AppFailure? moreError;
}

/// The trip history from the network, page by page (`loadMore`). Each page
/// is merged into the disk copy, which keeps the stations of trips the
/// API later strips (docs/api.md §6.3).
@riverpod
class TripHistoryPages extends _$TripHistoryPages {
  @override
  Future<TripPages?> build() async {
    final api = ref.watch(accountApiProvider);
    final cache = ref.watch(diskCacheProvider);
    if (api == null) return null;
    final batch = await api.trips(page: 0, size: tripPageSize);
    final r = appendTripPage(const [], batch, pageSize: tripPageSize);
    log.i('activity', 'trips loaded', {'count': r.trips.length, 'end': r.reachedEnd});
    unawaited(_save(cache, api.contract, api.accountId, r.trips));
    return TripPages(trips: r.trips, nextPage: 1, reachedEnd: r.reachedEnd);
  }

  /// Loads the next page; once at a time, nothing after the end.
  Future<void> loadMore() async {
    final current = state.value;
    final api = ref.read(accountApiProvider);
    if (current == null || api == null || current.reachedEnd || current.loadingMore) return;
    final cache = ref.read(diskCacheProvider);
    state = AsyncData(
      TripPages(
        trips: current.trips,
        nextPage: current.nextPage,
        reachedEnd: false,
        loadingMore: true,
      ),
    );
    try {
      final batch = await api.trips(page: current.nextPage, size: tripPageSize);
      final r = appendTripPage(current.trips, batch, pageSize: tripPageSize);
      log.i('activity', 'trip page loaded', {
        'page': current.nextPage,
        'count': r.trips.length,
        'end': r.reachedEnd,
      });
      unawaited(_save(cache, api.contract, api.accountId, r.trips));
      if (!ref.mounted) return;
      state = AsyncData(
        TripPages(trips: r.trips, nextPage: current.nextPage + 1, reachedEnd: r.reachedEnd),
      );
    } catch (e, st) {
      final f = AppFailure.from(e, st, 'trips');
      log.failure('activity', f, 'next trip page failed');
      if (!ref.mounted) return;
      state = AsyncData(
        TripPages(
          trips: current.trips,
          nextPage: current.nextPage,
          reachedEnd: false,
          moreError: f,
        ),
      );
    }
  }

  static Future<void> _save(
    DiskCache cache,
    String contract,
    String accountId,
    List<Trip> loaded,
  ) async {
    final own = decodeTripCache(
      (await cache.read(tripCacheKey(contract)))?.value,
      accountId: accountId,
    );
    final legacy = own != null
        ? null
        : decodeTripCache((await cache.read(legacyTripCacheKey))?.value, accountId: accountId);
    final known = own ?? legacy ?? const <Trip>[];
    await cache.write(
      tripCacheKey(contract),
      encodeTripCache(
        accountId: accountId,
        trips: mergeTripHistory(known: known, fresh: loaded),
      ),
    );
    // Moved into the city's own entry: the previous version's goes.
    if (legacy != null) await cache.remove(legacyTripCacheKey);
  }
}

/// What the trips list shows: the disk copy at once, merged with the
/// network pages when they come.
final class TripsView {
  const TripsView({
    required this.trips,
    this.loading = false,
    this.fromCache = false,
    this.error,
    this.reachedEnd = false,
    this.loadingMore = false,
    this.moreError,
  });

  final List<Trip> trips;

  /// The first page is on its way.
  final bool loading;

  /// Only the disk copy is shown.
  final bool fromCache;

  /// The first page failed.
  final AppFailure? error;
  final bool reachedEnd;
  final bool loadingMore;
  final AppFailure? moreError;

  bool get canLoadMore => !fromCache && !reachedEnd && !loadingMore && moreError == null;

  /// [trips] by local day (see [groupTripsByDay]).
  List<TripDay> get days => groupTripsByDay(trips);
}

/// The "à régler" card: null when nothing is due or signed out.
@riverpod
DueSummary? activityDue(Ref ref) {
  final balance = ref.watch(accountBalanceProvider).value;
  final view = ref.watch(tripsViewProvider);
  if (balance == null || view == null) return null;
  final sales = ref.watch(tripSalesProvider).value;
  return dueSummary(balance, [for (final t in view.trips) tripCharge(t, sales?.of(t))]);
}

/// Null when signed out.
@riverpod
TripsView? tripsView(Ref ref) {
  if (ref.watch(accountKeyProvider) == null) return null;
  final cached = ref.watch(cachedTripsProvider).value ?? const <Trip>[];
  final pages = ref.watch(tripHistoryPagesProvider);
  final p = pages.value;
  return TripsView(
    trips: p == null ? cached : mergeTripHistory(known: cached, fresh: p.trips),
    loading: pages.isLoading,
    fromCache: p == null,
    error: pages.hasError ? AppFailure.from(pages.error!, pages.stackTrace, 'trips') : null,
    reachedEnd: p?.reachedEnd ?? false,
    loadingMore: p?.loadingMore ?? false,
    moreError: p?.moreError,
  );
}

/// The trip sales (`GET /sales?infoType=TRIP`): payment state and station
/// names of the billed trips (docs/api.md §5.8, §6.6).
@riverpod
Future<TripSales> tripSales(Ref ref) async {
  final api = ref.watch(accountApiProvider);
  if (api == null) return TripSales(const []);
  final sales = await api.sales(
    infoType: SaleInfoType.trip,
    natures: const {TransactionNature.consumption},
    statuses: const {PaymentStatus.paid, PaymentStatus.toInvoice, PaymentStatus.toControl},
  );
  return TripSales(sales);
}

/// Card charges, newest first; empty when signed out.
@riverpod
Future<List<Transaction>> accountTransactions(Ref ref) async {
  final api = ref.watch(accountApiProvider);
  if (api == null) return const [];
  return sortTransactions(await api.transactions());
}

/// Paid subscription periods whose receipt can be downloaded.
@riverpod
Future<List<ReceiptRef>> periodReceiptList(Ref ref) async {
  final api = ref.watch(accountApiProvider);
  if (api == null) return const [];
  final sales = await api.sales(
    infoType: SaleInfoType.period,
    natures: const {TransactionNature.subscription},
    statuses: const {PaymentStatus.paid},
  );
  return periodReceipts(sales);
}

/// Stations of the last catalogue saved by the map, by number: names and
/// positions for the trips. Read from disk only, no network.
@riverpod
Future<Map<int, Station>> stationIndex(Ref ref, String contract) async {
  final catalog = await ref.watch(cachedCatalogProvider(contract).future);
  return {for (final s in catalog?.stations ?? const <Station>[]) s.number: s};
}

/// Downloads of bills and receipts in flight, by id, so that a row shows a
/// spinner and a second tap does nothing.
@riverpod
class DocumentDownloads extends _$DocumentDownloads {
  @override
  Set<String> build() {
    ref.watch(accountKeyProvider);
    return const {};
  }

  /// The PDF bill of a charge (docs/api.md §5.8). Throws an [AppFailure].
  Future<Uint8List?> bill(String transactionId) => _run(transactionId, (api) async {
    final bytes = await api.transactionBill(transactionId);
    log.i('activity', 'bill downloaded', {'bytes': bytes.length});
    return bytes;
  });

  /// The PDF receipt of a paid period (docs/api.md §5.6). The route is a
  /// `POST` that changes nothing on the server.
  Future<Uint8List?> receipt(ReceiptRef r) => _run(r.periodId, (api) async {
    final doc = (await api.periodReceipt(r.subscriptionId, r.periodId)).valueOrThrow;
    final bytes = doc.bytes();
    log.i('activity', 'receipt downloaded', {'bytes': bytes.length, 'pdf': doc.isPdf});
    return bytes;
  });

  /// The PDF of the terms in force (`GET /cgau/VLS/valid/file`), which a
  /// purchase accepts. Needs no account.
  Future<Uint8List?> terms(String contract) async {
    const id = 'terms';
    if (state.contains(id)) return null;
    final content = ref.read(contractContentApiProvider(contract));
    return _guard(id, () async => (await content.validCgauFile()).bytes());
  }

  /// Null when signed out or when the same download is already running.
  Future<Uint8List?> _run(String id, Future<Uint8List> Function(AccountApi api) fetch) async {
    final api = ref.read(accountApiProvider);
    if (api == null || state.contains(id)) return null;
    return _guard(id, () => fetch(api));
  }

  Future<Uint8List> _guard(String id, Future<Uint8List> Function() fetch) async {
    state = {...state, id};
    try {
      return await fetch();
    } catch (e, st) {
      final f = AppFailure.from(e, st, 'document');
      log.failure('activity', f, 'document download failed');
      throw f;
    } finally {
      if (ref.mounted) state = {...state}..remove(id);
    }
  }
}

// ---------------------------------------------------------------------------
// Statistics

/// Every statistic the API computes (docs/api.md §7.4).
const _statsTypes = {
  StatsType.tripsCounts,
  StatsType.tripsCountsMechanical,
  StatsType.tripsCountsElectric,
  StatsType.tripsDurations,
  StatsType.tripsRewards,
};

/// The statistics of one window. [key] names the window by its period and
/// any instant inside it.
@riverpod
Future<StatsSummary?> statsSummary(Ref ref, ({StatsPeriod period, DateTime at}) key) async {
  final api = ref.watch(accountApiProvider);
  if (api == null) return null;
  final w = StatsWindow.at(key.period, key.at);
  // The end bound is inclusive on the server side as far as the doc
  // knows; one second before the next window keeps its first bucket out.
  final series = await api.stats(
    period: key.period,
    start: w.start,
    end: w.end.subtract(const Duration(seconds: 1)),
    types: _statsTypes,
  );
  log.i('activity', 'stats loaded', {'period': key.period.api, 'series': series.length});
  return summarizeStats(series, w);
}

/// The straight-line distance of the window's trips in the local history,
/// with the station positions of the map's last catalogue. Null while
/// either is missing.
@riverpod
StraightLine? statsDistance(Ref ref, ({StatsPeriod period, DateTime at}) key) {
  final account = ref.watch(accountKeyProvider);
  if (account == null) return null;
  final trips = ref.watch(tripsViewProvider)?.trips;
  final stations = ref.watch(stationIndexProvider(account.contract)).value;
  if (trips == null || stations == null || stations.isEmpty) return null;
  LatLng? position(int n) => stations[n]?.position;
  return straightLineDistance(trips, StatsWindow.at(key.period, key.at), position);
}

// ---------------------------------------------------------------------------

/// Clears the cached trip history of a city once its session ends, whichever
/// city is on screen; the other cities keep theirs. Kept alive from the
/// first activity screen so that it sees the sign-out. Once the stored
/// sessions are read, signed in nowhere, it also clears every history left
/// by a session that ended in another run.
// keepAlive: must outlive the screens to observe the sign-out.
@Riverpod(keepAlive: true)
bool activityCacheJanitor(Ref ref) {
  final cache = ref.watch(diskCacheProvider);
  ref.listen(citySessionsProvider, (previous, next) {
    if (!next.known) return;
    if (next.byContract.isEmpty) {
      // The per-city entries share the previous version's key as prefix.
      unawaited(cache.removePrefix(legacyTripCacheKey));
      log.i('activity', 'cached trip history cleared');
      return;
    }
    final ended = [
      for (final s in previous?.byContract.values ?? const <SignedIn>[])
        if (!next.byContract.containsKey(s.contract)) s,
    ];
    for (final s in ended) {
      unawaited(_forget(cache, s));
    }
  }, fireImmediately: true);
  return true;
}

/// Removes the history of [ended], and the previous version's entry when
/// it was that account's.
Future<void> _forget(DiskCache cache, SignedIn ended) async {
  await cache.remove(tripCacheKey(ended.contract));
  final legacy = (await cache.read(legacyTripCacheKey))?.value;
  if (decodeTripCache(legacy, accountId: ended.accountId) != null) {
    await cache.remove(legacyTripCacheKey);
  }
  log.i('activity', 'cached trip history cleared', {'city': ended.contract});
}
