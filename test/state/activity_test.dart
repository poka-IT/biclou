import 'dart:async';

import 'package:biclou/data/account/models/payment.dart';
import 'package:biclou/data/account/models/stats.dart';
import 'package:biclou/data/account/models/trip.dart';
import 'package:biclou/domain/activity.dart';
import 'package:biclou/state/activity.dart';
import 'package:biclou/state/session.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';
import 'activity_fakes.dart';

Trip _trip(String id, DateTime start, {int? from, int? to}) => Trip(
  id: id,
  status: TripStatus.finished,
  startedAt: start,
  startStation: from,
  endStation: to,
  price: 0,
);

void main() {
  late MemoryDiskCache cache;
  late FakeAccountApi api;

  ProviderContainer container({TestSession? session}) {
    final c = testContainer(
      overrides: [
        ...seamOverrides(cache: cache),
        ...activityOverrides(api: api, session: session),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  /// Keeps [provider] alive and waits for the futures in flight.
  Future<void> settle() => Future<void>.delayed(Duration.zero);

  setUp(() {
    cache = MemoryDiskCache();
    api = FakeAccountApi();
  });

  group('trip history', () {
    test('shows the disk copy first, then the network page merged into it', () async {
      final old = _trip('old', DateTime.utc(2026, 1, 5, 12), from: 1, to: 2);
      await cache.write(
        tripCacheKey('toulouse'),
        encodeTripCache(accountId: 'acc-1', trips: [old]),
      );
      api.tripPages = {
        0: [_trip('new', DateTime.utc(2026, 12, 10, 12))],
      };
      final network = Completer<void>();
      api.tripGate = network.future;
      final c = container();
      c.listen(tripsViewProvider, (_, _) {});
      await c.read(cachedTripsProvider.future);
      final first = c.read(tripsViewProvider)!;
      expect(first.trips.map((t) => t.id), ['old']);
      expect(first.fromCache, isTrue);
      expect(first.loading, isTrue);

      network.complete();
      await c.read(tripHistoryPagesProvider.future);
      final view = c.read(tripsViewProvider)!;
      expect(view.fromCache, isFalse);
      expect(view.trips.map((t) => t.id), ['new', 'old']);
    });

    test('each page is saved to disk for this account', () async {
      api.tripPages = {
        0: [_trip('a', DateTime.utc(2026, 12, 10, 12), from: 1, to: 2)],
      };
      final c = container();
      c.listen(tripHistoryPagesProvider, (_, _) {});
      await c.read(tripHistoryPagesProvider.future);
      await settle();
      final saved = decodeTripCache(
        cache.entries[tripCacheKey('toulouse')]?.value,
        accountId: 'acc-1',
      );
      expect(saved?.single.startStation, 1);
    });

    test('each city keeps its own history', () async {
      final lyon = _trip('lyon', DateTime.utc(2026, 6, 1, 12), from: 7, to: 8);
      await cache.write(tripCacheKey('lyon'), encodeTripCache(accountId: 'acc-2', trips: [lyon]));
      api.tripPages = {
        0: [_trip('a', DateTime.utc(2026, 12, 10, 12), from: 1, to: 2)],
      };
      final c = container();
      c.listen(tripHistoryPagesProvider, (_, _) {});
      await c.read(tripHistoryPagesProvider.future);
      await settle();

      final kept = decodeTripCache(cache.entries[tripCacheKey('lyon')]?.value, accountId: 'acc-2');
      expect(kept?.single.id, 'lyon');
      expect(await c.read(cachedTripsProvider.future), isNotNull);
    });

    test('the single history of the previous version is read, then moved to its city', () async {
      final old = _trip('old', DateTime.utc(2026, 1, 5, 12), from: 1, to: 2);
      await cache.write(legacyTripCacheKey, encodeTripCache(accountId: 'acc-1', trips: [old]));
      api.tripPages = {
        0: [_trip('new', DateTime.utc(2026, 12, 10, 12))],
      };
      final c = container();
      expect((await c.read(cachedTripsProvider.future))?.single.id, 'old');

      c.listen(tripHistoryPagesProvider, (_, _) {});
      await c.read(tripHistoryPagesProvider.future);
      await settle();
      final saved = decodeTripCache(
        cache.entries[tripCacheKey('toulouse')]?.value,
        accountId: 'acc-1',
      );
      expect(saved?.map((t) => t.id), ['new', 'old']);
      expect(cache.entries.containsKey(legacyTripCacheKey), isFalse);
    });

    test('another account never sees the cached history', () async {
      await cache.write(
        tripCacheKey('toulouse'),
        encodeTripCache(accountId: 'someone-else', trips: [_trip('x', DateTime.utc(2026))]),
      );
      final c = container();
      expect(await c.read(cachedTripsProvider.future), isNull);
    });

    test('loads more pages until a short one, then stops calling', () async {
      api.tripPages = {
        0: [
          for (var i = 0; i < tripPageSize; i++)
            _trip('p0-$i', DateTime.utc(2026, 12, 1).subtract(Duration(hours: i))),
        ],
        1: [_trip('last', DateTime.utc(2026, 1, 1))],
      };
      final c = container();
      c.listen(tripHistoryPagesProvider, (_, _) {});
      await c.read(tripHistoryPagesProvider.future);
      expect(c.read(tripsViewProvider)!.canLoadMore, isTrue);

      await c.read(tripHistoryPagesProvider.notifier).loadMore();
      final view = c.read(tripsViewProvider)!;
      expect(view.trips, hasLength(tripPageSize + 1));
      expect(view.reachedEnd, isTrue);
      expect(view.canLoadMore, isFalse);

      await c.read(tripHistoryPagesProvider.notifier).loadMore();
      expect(api.tripPageCalls, [0, 1]);
    });

    test('a failed page keeps the loaded trips and says so', () async {
      api.tripPages = {
        0: [
          for (var i = 0; i < tripPageSize; i++)
            _trip('p0-$i', DateTime.utc(2026, 12, 1).subtract(Duration(hours: i))),
        ],
      };
      api.tripErrors = {1: offline()};
      final c = container();
      c.listen(tripHistoryPagesProvider, (_, _) {});
      await c.read(tripHistoryPagesProvider.future);
      await c.read(tripHistoryPagesProvider.notifier).loadMore();
      final view = c.read(tripsViewProvider)!;
      expect(view.trips, hasLength(tripPageSize));
      expect(view.moreError, isNotNull);
      expect(view.canLoadMore, isFalse);
    });

    test('signed out: no view at all', () async {
      final c = container(session: TestSession(const SignedOut()));
      expect(c.read(tripsViewProvider), isNull);
    });
  });

  group('cache janitor', () {
    Future<void> cached(String key, String accountId) =>
        cache.write(key, encodeTripCache(accountId: accountId, trips: const []));

    ProviderContainer withCities(FakeCitySessions cities) {
      final c = testContainer(
        overrides: [
          ...seamOverrides(cache: cache),
          ...activityOverrides(api: api),
          citySessionsProvider.overrideWith(() => cities),
        ],
      );
      addTearDown(c.dispose);
      c.read(activityCacheJanitorProvider);
      return c;
    }

    test('clears the cached history when the user signs out', () async {
      await cached(tripCacheKey('toulouse'), 'acc-1');
      final c = withCities(FakeCitySessions(signedInCities({'toulouse': 'acc-1'})));
      await settle();
      expect(cache.entries.containsKey(tripCacheKey('toulouse')), isTrue);

      await c.read(citySessionsProvider.notifier).signOut('toulouse');
      await settle();
      expect(cache.entries.containsKey(tripCacheKey('toulouse')), isFalse);
    });

    test('signing out of one city keeps the history of the others', () async {
      await cached(tripCacheKey('toulouse'), 'acc-1');
      await cached(tripCacheKey('lyon'), 'acc-2');
      await cached(legacyTripCacheKey, 'acc-1');
      final c = withCities(
        FakeCitySessions(signedInCities({'toulouse': 'acc-1', 'lyon': 'acc-2'})),
      );
      await settle();

      await c.read(citySessionsProvider.notifier).signOut('lyon');
      await settle();
      expect(cache.entries.keys, unorderedEquals([tripCacheKey('toulouse'), legacyTripCacheKey]));

      await c.read(citySessionsProvider.notifier).signOut('toulouse');
      await settle();
      expect(
        cache.entries,
        isEmpty,
        reason: 'the single history of the previous version belonged to Toulouse',
      );
    });

    test('created signed in nowhere, it clears every history left by an earlier run', () async {
      await cached(tripCacheKey('toulouse'), 'acc-1');
      await cached(tripCacheKey('lyon'), 'acc-2');
      await cached(legacyTripCacheKey, 'acc-1');
      withCities(FakeCitySessions(signedInCities({})));
      await settle();
      expect(cache.entries, isEmpty);
    });

    test('waits for the stored sessions before clearing anything', () async {
      await cached(tripCacheKey('toulouse'), 'acc-1');
      withCities(FakeCitySessions(const SignedInCities.unknown()));
      await settle();
      expect(cache.entries.containsKey(tripCacheKey('toulouse')), isTrue);
    });
  });

  group('statistics', () {
    test('asks the window bounds and sums the series', () async {
      api.statsList = const [
        StatsSeries(
          type: StatsType.tripsCounts,
          rawType: 'TRIPS_COUNTS',
          periodicity: StatsPeriod.year,
          total: 3,
          values: {'MAY': 3},
        ),
        StatsSeries(
          type: StatsType.tripsDurations,
          rawType: 'TRIPS_DURATIONS',
          periodicity: StatsPeriod.year,
          total: 30,
        ),
      ];
      final c = container();
      final key = (period: StatsPeriod.year, at: DateTime(2026, 6, 1));
      final s = (await c.read(statsSummaryProvider(key).future))!;
      expect(s.trips, 3);
      expect(s.averageMinutes, 10);
      final call = api.statsCalls.single;
      expect(call.start, DateTime(2026));
      expect(call.end, DateTime(2027).subtract(const Duration(seconds: 1)));
    });
  });

  group('documents', () {
    test('a bill downloads once even when tapped twice', () async {
      final c = container();
      final downloads = c.read(documentDownloadsProvider.notifier);
      c.listen(documentDownloadsProvider, (_, _) {});
      final first = downloads.bill('tx-1');
      expect(c.read(documentDownloadsProvider), {'tx-1'});
      expect(await downloads.bill('tx-1'), isNull);
      expect(await first, isNotNull);
      expect(api.billCalls, 1);
      expect(c.read(documentDownloadsProvider), isEmpty);
    });

    test('a period receipt decodes its base64 PDF', () async {
      final c = container();
      c.listen(documentDownloadsProvider, (_, _) {});
      final bytes = await c
          .read(documentDownloadsProvider.notifier)
          .receipt(const ReceiptRef(subscriptionId: 's', periodId: 'p'));
      expect(String.fromCharCodes(bytes!.take(5)), '%PDF-');
    });
  });

  group('invoices', () {
    test('transactions come newest first', () async {
      api.transactionList = [
        Transaction(id: 'old', createdAt: DateTime.utc(2026, 1, 1)),
        Transaction(id: 'new', createdAt: DateTime.utc(2026, 3, 1)),
      ];
      final c = container();
      final txs = await c.read(accountTransactionsProvider.future);
      expect(txs.map((t) => t.id), ['new', 'old']);
    });
  });
}
