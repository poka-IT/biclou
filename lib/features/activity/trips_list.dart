import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../data/account/models/trip.dart';
import '../../data/stations/station.dart';
import '../../data/stations/station_names.dart';
import '../../domain/activity.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/activity.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/chips.dart' show SectionLabel;
import '../../ui/widgets/failure_view.dart';
import '../../ui/widgets/layout.dart';
import 'trip_sheet.dart';
import 'widgets.dart';

/// The trips of the activity tab, by day, with the next pages loaded at
/// the end of the list.
class TripsSliver extends ConsumerWidget {
  const TripsSliver({
    super.key,
    required this.contract,
    required this.currency,
    required this.brand,
  });

  final String contract;
  final String currency;
  final String brand;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final view = ref.watch(tripsViewProvider);
    if (view == null) return const SliverToBoxAdapter();
    final sales = ref.watch(tripSalesProvider).value ?? TripSales(const []);
    final stations = ref.watch(stationIndexProvider(contract)).value ?? const <int, Station>{};

    if (view.trips.isEmpty) {
      final Widget body;
      if (view.loading) {
        body = const LoadingBlock();
      } else if (view.error != null) {
        body = FailureView(
          failure: view.error!,
          brand: brand,
          onRetry: () => ref.invalidate(tripHistoryPagesProvider),
        );
      } else {
        body = EmptyState(
          icon: LucideIcons.bike,
          title: l.activityEmptyTitle,
          body: l.activityEmptyBody,
        );
      }
      return SliverToBoxAdapter(child: body);
    }

    return SliverMainAxisGroup(
      slivers: [
        if (view.error != null)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(Space.page, Space.l, Space.page, 0),
              child: FailureBanner(
                failure: view.error!,
                brand: brand,
                onRetry: () => ref.invalidate(tripHistoryPagesProvider),
              ),
            ),
          )
        else if (view.fromCache)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(Space.page, Space.l, Space.page, 0),
              child: Text(l.activityFromCache, style: TextStyles.secondary),
            ),
          ),
        for (final day in view.days) ...[
          SliverToBoxAdapter(
            child: SectionLabel(day.day == null ? l.activityUndated : Fmt.day(day.day!)),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.page),
              child: InfoList(
                children: [
                  for (final t in day.trips)
                    TripRow(
                      trip: t,
                      charge: tripCharge(t, sales.of(t)),
                      currency: currency,
                      stations: stationNames(l, t, sales, stations),
                      onTap: () => showTripSheet(
                        context,
                        trip: t,
                        charge: tripCharge(t, sales.of(t)),
                        currency: currency,
                        stations: stationNames(l, t, sales, stations),
                        startPosition: stations[t.startStation]?.position,
                        endPosition: stations[t.endStation]?.position,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
        SliverToBoxAdapter(
          child: _Footer(view: view, brand: brand),
        ),
      ],
    );
  }
}

/// Start and end station names: the map's catalogue, else the billed copy
/// of the trip, else the number; null when the API stripped the station.
({String? start, String? end}) stationNames(
  L10n l,
  Trip t,
  TripSales sales,
  Map<int, Station> stations,
) {
  final billed = sales.stationNames(t);
  String? name(int? number, String? billedName) {
    final station = number == null ? null : stations[number];
    if (station != null) return station.name;
    if (billedName != null && billedName.trim().isNotEmpty) return prettyStationName(billedName);
    if (number != null) return l.activityStationNumber(number);
    return null;
  }

  return (
    start: name(t.startStation, t.startStationName ?? billed.start),
    end: name(t.endStation, t.endStationName ?? billed.end),
  );
}

String bikeLabel(L10n l, TripBikeType type) => switch (type) {
  TripBikeType.electric => l.activityBikeElectric,
  TripBikeType.mechanical => l.activityBikeMechanical,
  TripBikeType.unknown => l.activityBikeUnknown,
};

String? tripDuration(Trip t) {
  final minutes = t.durationMinutes;
  if (minutes != null) return Fmt.duration(Duration(minutes: minutes));
  final start = t.startedAt;
  final end = t.endedAt;
  return start != null && end != null ? Fmt.duration(end.difference(start)) : null;
}

/// One trip: bike type, duration, times and stations, cost and its state.
class TripRow extends StatelessWidget {
  const TripRow({
    super.key,
    required this.trip,
    required this.charge,
    required this.currency,
    required this.stations,
    this.onTap,
  });

  final Trip trip;
  final TripCharge charge;
  final String currency;
  final ({String? start, String? end}) stations;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final electric = trip.bikeType == TripBikeType.electric;
    final duration = tripDuration(trip);
    final bike = bikeLabel(l, trip.bikeType);
    final start = trip.startedAt;
    final end = trip.endedAt;
    final times = start == null
        ? null
        : end == null
        ? Fmt.time(start)
        : l.activityTripTimes(Fmt.time(start), Fmt.time(end));
    final route = stations.start != null && stations.end != null
        ? l.activityTripRoute(stations.start!, stations.end!)
        : null;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Space.l, vertical: Space.m),
        child: Row(
          children: [
            IconTile(
              icon: electric ? LucideIcons.zap : LucideIcons.bike,
              color: electric ? Palette.electric : Palette.mechanical,
            ),
            const SizedBox(width: Space.l),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    duration == null ? bike : l.activityTripTitle(duration, bike),
                    style: TextStyles.rowTitle,
                  ),
                  if (times != null)
                    Text(times, style: TextStyles.secondary.merge(TextStyles.tabular)),
                  if (route != null)
                    Text(
                      route,
                      style: TextStyles.secondary,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
            const SizedBox(width: Space.m),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (charge.amount != null)
                  Text(
                    Fmt.money(charge.amount!, currency: currency),
                    style: TextStyles.bodyStrong.merge(TextStyles.tabular),
                  ),
                const SizedBox(height: Space.xs),
                ChargeChip(charge.state),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Footer extends ConsumerWidget {
  const _Footer({required this.view, required this.brand});

  final TripsView view;
  final String brand;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final notifier = ref.read(tripHistoryPagesProvider.notifier);
    final Widget child;
    if (view.loadingMore) {
      child = const Center(child: CircularProgressIndicator());
    } else if (view.moreError != null) {
      child = FailureBanner(failure: view.moreError!, brand: brand, onRetry: notifier.loadMore);
    } else if (view.reachedEnd) {
      child = Text(l.activityHistoryEnd, style: TextStyles.secondary, textAlign: TextAlign.center);
    } else if (view.canLoadMore) {
      child = Center(
        child: TextButton(onPressed: notifier.loadMore, child: Text(l.activityLoadMore)),
      );
    } else {
      child = const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.page, Space.xl, Space.page, 0),
      child: child,
    );
  }
}
