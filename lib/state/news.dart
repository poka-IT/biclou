import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' show ProviderListenableSelect;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../core/log/log.dart';
import '../data/account/models/content.dart';
import '../domain/closings.dart';
import 'services.dart';
import 'stations.dart';

part 'news.g.dart';

/// Station events change a few times a day: refreshed this often while
/// listened to (the news screen, the badge on the map).
const eventsPeriod = Duration(minutes: 10);

/// Station events of [contract] (closings, works), `GET /events`, one page
/// of 100 like the official app. Polled like the stations (AGENTS.md).
@riverpod
Future<List<ContractEvent>> stationEvents(Ref ref, String contract) async {
  final timer = Timer(eventsPeriod, ref.invalidateSelf);
  ref.onDispose(timer.cancel);
  final page = await ref.watch(contractContentApiProvider(contract)).events();
  log.i('news', 'events loaded', {'count': page.items.length});
  return page.items;
}

/// The events sorted for the news screen, with the stations' map names.
@riverpod
Future<Closings> closings(Ref ref, String contract) async {
  final stations = ref.watch(stationsProvider(contract).select((v) => v.stations));
  final events = await ref.watch(stationEventsProvider(contract).future);
  return sortClosings(events: events, stations: stations, now: clock.now());
}

/// Closings in force, for a badge on the map's bell. Zero while unknown.
@riverpod
int activeClosingsCount(Ref ref, String contract) {
  final events = ref.watch(stationEventsProvider(contract)).value;
  return events == null ? 0 : activeClosingCount(events, clock.now());
}

/// The contract's news feed (RSS). Read only when the contract enables it
/// (`Contract.newsEnabled`).
@riverpod
Future<List<NewsItem>> newsFeed(Ref ref, String contract) async {
  final items = await ref.watch(contractContentApiProvider(contract)).news();
  log.i('news', 'news loaded', {'count': items.length});
  return items;
}
