import 'dart:async';

import 'package:clock/clock.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../core/log/log.dart';
import '../data/stations/bike.dart';
import '../data/stations/station.dart';
import '../data/stations/stations_api.dart';
import '../domain/stations_view.dart';
import 'services.dart';

part 'stations.g.dart';

/// How often each source is refreshed while someone looks at it. The live
/// feed is tiny (7 KB) and refreshed every 5 s upstream; the catalogue is
/// larger (54 KB gzip) and only adds station states and new stations.
const livePeriod = Duration(seconds: 20);
const catalogPeriod = Duration(minutes: 3);
const bikesPeriod = Duration(seconds: 15);
const terminalsPeriod = Duration(hours: 1);

/// A failed catalogue fetch is tried again at the live feed's pace rather
/// than after a full [catalogPeriod].
const catalogRetry = livePeriod;

/// Last catalogue saved on disk, shown at once on a cold start.
@riverpod
Future<Catalog?> cachedCatalog(Ref ref, String contract) async {
  final cached = await ref.watch(diskCacheProvider).read('stations.$contract');
  final raw = cached?.value;
  if (raw is! List) return null;
  return Catalog(parseStations(raw), cached!.savedAt, fromCache: true);
}

/// Station catalogue (v4) from the network, refreshed while listened to.
///
/// Polling: a one-shot timer re-armed by each build invalidates the
/// provider. Requests never overlap, the previous value stays visible during
/// a refresh, and the timer stops while the provider is paused (screen
/// covered, tab inactive), with one fetch on resume (AGENTS.md, "Polling").
/// A failure re-arms the timer for [catalogRetry].
@riverpod
Future<Catalog> networkCatalog(Ref ref, String contract) async {
  var timer = Timer(catalogPeriod, ref.invalidateSelf);
  ref.onDispose(() => timer.cancel());
  final List<Object?> raw;
  try {
    raw = await ref.watch(stationsApiProvider).stationsRaw(contract);
  } catch (_) {
    timer.cancel();
    if (ref.mounted) timer = Timer(catalogRetry, ref.invalidateSelf);
    rethrow;
  }
  unawaited(ref.read(diskCacheProvider).write('stations.$contract', raw));
  return Catalog(parseStations(raw), clock.now().toUtc());
}

/// GBFS live counts, refreshed every [livePeriod] while listened to.
@riverpod
Future<LiveFeed> liveFeed(Ref ref, String contract) async {
  final timer = Timer(livePeriod, ref.invalidateSelf);
  ref.onDispose(timer.cancel);
  return ref.watch(stationsApiProvider).live(contract);
}

/// Stations with a card payment terminal (GBFS station information). The
/// equipment changes rarely: one fetch per [terminalsPeriod], and a failure
/// is tried again after [catalogRetry]. Until it answers, the v4 flag alone
/// marks the terminals.
@riverpod
Future<Set<int>> cardTerminals(Ref ref, String contract) async {
  var timer = Timer(terminalsPeriod, ref.invalidateSelf);
  ref.onDispose(() => timer.cancel());
  try {
    return await ref.watch(stationsApiProvider).cardTerminals(contract);
  } catch (_) {
    timer.cancel();
    if (ref.mounted) timer = Timer(catalogRetry, ref.invalidateSelf);
    rethrow;
  }
}

/// The stations of [contract] as the map shows them (see [mergeStations]).
@riverpod
StationsView stations(Ref ref, String contract) {
  final network = ref.watch(networkCatalogProvider(contract));
  final live = ref.watch(liveFeedProvider(contract));
  return mergeStations(
    cached: ref.watch(cachedCatalogProvider(contract)).value,
    network: network.value,
    live: live.value,
    terminals: ref.watch(cardTerminalsProvider(contract)).value,
    networkError: network.error,
    liveError: live.error,
  );
}

/// Bikes docked at one station, refreshed every [bikesPeriod] while the
/// station sheet is open. The record key keeps the family argument a value.
@riverpod
Future<List<Bike>> stationBikes(Ref ref, ({String contract, int station}) key) async {
  final timer = Timer(bikesPeriod, ref.invalidateSelf);
  ref.onDispose(timer.cancel);
  final bikes = await ref.watch(stationsApiProvider).bikes(key.contract, key.station);
  log.d('stations', 'bikes loaded', {'station': key.station, 'count': bikes.length});
  return bikes;
}
