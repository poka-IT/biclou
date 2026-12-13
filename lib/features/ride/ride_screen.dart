import 'package:clock/clock.dart';
import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/error/failure.dart';
import '../../core/format.dart';
import '../../core/geo.dart';
import '../../data/account/models/trip.dart';
import '../../data/stations/station.dart';
import '../../domain/planner.dart';
import '../../domain/ride.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/account.dart';
import '../../state/city.dart';
import '../../state/location.dart';
import '../../state/plan.dart';
import '../../state/ride.dart';
import '../../state/stations.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/chips.dart';
import '../../ui/widgets/countdown.dart';
import '../../ui/widgets/failure_view.dart';
import '../../ui/widgets/layout.dart';
import '../../ui/widgets/sign_in_required.dart';
import 'keep_screen_on.dart';
import 'ride_widgets.dart';
import 'unlock_screen.dart' show unlockPath;

/// "Trajet en cours" (mockup 05): elapsed time, the bike, and the planned
/// arrival with its live docks; proposes another station when it fills up.
/// Opens the end of ride when the trip leaves `trips/ongoing`
/// (docs/api.md §6.3).
class RideScreen extends ConsumerStatefulWidget {
  const RideScreen({super.key, required this.contract});

  final String contract;

  @override
  ConsumerState<RideScreen> createState() => _RideScreenState();
}

class _RideScreenState extends ConsumerState<RideScreen> {
  /// The alert the user dismissed with "Garder": station and status.
  (int, ArrivalStatus)? _kept;

  void _onRide(AsyncValue<OngoingTrip?>? previous, AsyncValue<OngoingTrip?> next) {
    final followed = previous?.value;
    if (followed == null || next is! AsyncData<OngoingTrip?>) return;
    if (rideEnded(followed.id, [?next.value]) && mounted) {
      context.pushReplacement('/ride/end/${followed.id}');
    }
  }

  void _close() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    ref.listen(currentRideProvider, _onRide);
    final brand = ref.watch(currentContractProvider)?.displayName ?? '';
    final signedIn = ref.watch(accountApiProvider) != null;
    final rideAsync = ref.watch(currentRideProvider);
    final ride = rideAsync.value;
    final plan = ref.watch(activePlanControllerProvider);
    final stations = ref.watch(stationsProvider(widget.contract)).stations;
    final arrival = plan != null && plan.contract == widget.contract
        ? stations.firstWhereOrNull((s) => s.number == plan.arrivalStation)
        : null;

    final Widget body;
    if (!signedIn) {
      body = SignInRequired(brand: brand);
    } else if (ride == null) {
      if (rideAsync.hasError) {
        body = FailureView(
          failure: AppFailure.from(rideAsync.error!),
          brand: brand,
          onRetry: () => ref.invalidate(ongoingRidesProvider),
        );
      } else if (rideAsync.isLoading) {
        body = const Center(child: CircularProgressIndicator());
      } else {
        body = EmptyState(
          icon: LucideIcons.bike,
          title: l.rideNone,
          body: l.rideNoneBody,
          action: FilledButton(onPressed: () => context.go('/'), child: Text(l.rideBackToMap)),
        );
      }
    } else {
      body = ListView(
        padding: const EdgeInsets.fromLTRB(Space.page, 0, Space.page, Space.xl),
        children: [
          _Elapsed(ride: ride, contract: widget.contract),
          if (rideAsync.hasError) ...[
            const SizedBox(height: Space.s),
            Text(l.rideStale, style: TextStyles.secondary.copyWith(color: Palette.warning)),
          ],
          _Group(ride: ride, stations: stations),
          const SizedBox(height: Space.xl),
          if (plan != null && plan.contract == widget.contract) ...[
            _ArrivalCard(
              plan: plan,
              arrival: arrival,
              stations: stations,
              kept: _kept,
              onKeep: (k) => setState(() => _kept = k),
            ),
          ] else
            _NearbyDocks(stations: stations),
          const SizedBox(height: Space.xl),
          InfoList(
            children: [
              InfoRow(
                icon: LucideIcons.circleCheck,
                iconColor: Palette.success,
                title: l.rideDockHint,
              ),
              InfoRow(
                icon: LucideIcons.circleAlert,
                iconColor: Palette.warning,
                title: l.rideNotEndingHint,
              ),
            ],
          ),
        ],
      );
    }

    return KeepScreenOn(
      when: ride != null,
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              ScreenHeader(
                title: arrival != null ? l.rideHeadingTo(arrival.name) : l.rideTitle,
                onLeading: _close,
                leadingIcon: LucideIcons.chevronDown,
                leadingTooltip: l.close,
              ),
              Expanded(child: body),
            ],
          ),
        ),
      ),
    );
  }
}

/// The running time, the bike and where it was taken.
class _Elapsed extends ConsumerWidget {
  const _Elapsed({required this.ride, required this.contract});

  final OngoingTrip ride;
  final String contract;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final started = ride.startedAt;
    final from = ride.startStation == null
        ? null
        : ref.watch(
            stationsProvider(contract).select(
              (v) => v.stations.firstWhereOrNull((s) => s.number == ride.startStation)?.name,
            ),
          );
    final subs = ref.watch(rideSubscriptionsProvider).value;
    final offers = ref.watch(rideOffersProvider(contract)).value;
    final sub = subs?.firstWhereOrNull((s) => s.id == ride.subscriptionId);
    final bike = ride.bikeNumber;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (started != null)
          ElapsedText(
            since: started,
            style: TextStyles.figure.copyWith(color: Palette.success),
          ),
        if (bike != null && started != null)
          Text(
            from == null
                ? l.rideBikeSince(bike, Fmt.time(started))
                : l.rideBikeFrom(bike, from, Fmt.time(started)),
            style: TextStyles.body.copyWith(color: Palette.text2),
          ),
        if (sub != null) ...[
          const SizedBox(height: Space.xs),
          Text(
            l.rideWith(subscriptionLabel(l, sub, offers, clock.now())),
            style: TextStyles.secondary,
          ),
        ],
      ],
    );
  }
}

/// The friends' bikes riding on this account, and the way to release one
/// more at the station of [ride] (docs/api.md §6.7).
class _Group extends ConsumerWidget {
  const _Group({required this.ride, required this.stations});

  final OngoingTrip ride;
  final List<Station> stations;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final trips = ref.watch(ongoingRidesProvider).value ?? const <OngoingTrip>[];
    final others = [
      for (final t in trips)
        if (t.id != ride.id) ?t.bikeNumber,
    ];
    final from = ride.startStation;
    final canAdd = from != null && trips.length < maxRiders;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (others.isNotEmpty) ...[
          const SizedBox(height: Space.m),
          Row(
            children: [
              const Icon(LucideIcons.users, size: 18, color: Palette.friend),
              const SizedBox(width: Space.s),
              Expanded(
                child: Text(
                  l.rideFriendsBikes(others.length, others.join(', ')),
                  style: TextStyles.body.copyWith(color: Palette.friend),
                ),
              ),
            ],
          ),
        ],
        if (canAdd)
          TextButton.icon(
            onPressed: () => context.push(unlockPath(from, friend: true)),
            style: TextButton.styleFrom(
              foregroundColor: Palette.friend,
              padding: EdgeInsets.zero,
            ),
            icon: const Icon(LucideIcons.userPlus, size: 18),
            label: Text(l.rideAddFriend),
          ),
      ],
    );
  }
}

/// The planned arrival, its live docks and, when it fills up, the nearest
/// other station with docks ([checkArrival]).
class _ArrivalCard extends ConsumerWidget {
  const _ArrivalCard({
    required this.plan,
    required this.arrival,
    required this.stations,
    required this.kept,
    required this.onKeep,
  });

  final ActivePlan plan;
  final Station? arrival;
  final List<Station> stations;
  final (int, ArrivalStatus)? kept;
  final ValueChanged<(int, ArrivalStatus)> onKeep;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final check = checkArrival(
      arrival: plan.arrivalStation,
      stations: stations,
      destination: plan.destination,
      riders: plan.riders,
    );
    final station = arrival;
    final name = station?.name ?? '${plan.arrivalStation}';
    final showAlert =
        check.status != ArrivalStatus.ok && kept != (plan.arrivalStation, check.status);
    final alt = check.alternative;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.rideArrivalLabel.toUpperCase(), style: TextStyles.label),
              const SizedBox(height: Space.xs),
              Text(name, style: TextStyles.section),
              if (station != null) ...[
                const SizedBox(height: Space.xs),
                Text(
                  l.rideDocks(station.stands),
                  style: TextStyles.bodyStrong.copyWith(
                    color: switch (check.status) {
                      ArrivalStatus.ok => Palette.success,
                      ArrivalStatus.tight => Palette.warning,
                      _ => Palette.danger,
                    },
                  ),
                ),
                Text(
                  l.rideWalkToDestination(
                    Fmt.duration(walkingTime(metresBetween(plan.destination, station.position))),
                    plan.destinationLabel,
                  ),
                  style: TextStyles.secondary,
                ),
              ],
              const SizedBox(height: Space.m),
              Wrap(
                spacing: Space.s,
                runSpacing: Space.s,
                children: [
                  if (station != null)
                    FilledButton.icon(
                      onPressed: () => openCyclingDirections(station.position, station.name),
                      icon: const Icon(LucideIcons.navigation, size: 18),
                      label: Text(l.rideDirections),
                    ),
                  OutlinedButton(
                    onPressed: () => _changeArrival(context, ref),
                    child: Text(l.rideChangeArrival),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (showAlert) ...[
          const SizedBox(height: Space.l),
          AppCard(
            color: Palette.warning.withValues(alpha: 0.14),
            child: Semantics(
              liveRegion: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(LucideIcons.triangleAlert, color: Palette.warning, size: 20),
                      const SizedBox(width: Space.s),
                      Expanded(
                        child: Text(switch (check.status) {
                          ArrivalStatus.tight => l.rideArrivalTightTitle(name),
                          ArrivalStatus.full => l.rideArrivalFullTitle(name),
                          _ => l.rideArrivalClosedTitle(name),
                        }, style: TextStyles.bodyStrong),
                      ),
                    ],
                  ),
                  const SizedBox(height: Space.s),
                  if (check.status == ArrivalStatus.tight && station != null)
                    Text(l.rideArrivalTightBody(station.stands), style: TextStyles.body),
                  Text(
                    alt == null
                        ? l.rideArrivalNoAlternative
                        : l.rideArrivalAlternative(
                            alt.station.name,
                            alt.available,
                            Fmt.duration(alt.walk),
                          ),
                    style: TextStyles.body.copyWith(color: Palette.text2),
                  ),
                  const SizedBox(height: Space.m),
                  Wrap(
                    spacing: Space.s,
                    runSpacing: Space.s,
                    children: [
                      if (alt != null)
                        FilledButton(
                          onPressed: () => ref
                              .read(activePlanControllerProvider.notifier)
                              .moveArrival(alt.station.number),
                          child: Text(l.rideGoTo(alt.station.name)),
                        ),
                      if (check.status == ArrivalStatus.tight)
                        TextButton(
                          onPressed: () => onKeep((plan.arrivalStation, check.status)),
                          child: Text(l.rideKeep(name)),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _changeArrival(BuildContext context, WidgetRef ref) async {
    final l = L10n.of(context);
    final candidates = arrivalCandidates(
      stations: stations,
      destination: plan.destination,
      exclude: plan.arrivalStation,
    );
    final chosen = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(Space.page, 0, Space.page, Space.l),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.rideChooseArrival, style: TextStyles.section),
              const SizedBox(height: Space.m),
              if (candidates.isEmpty)
                Text(
                  l.rideArrivalNoAlternative,
                  style: TextStyles.body.copyWith(color: Palette.text2),
                )
              else
                InfoList(
                  children: [
                    for (final c in candidates)
                      InfoRow(
                        icon: LucideIcons.mapPin,
                        iconColor: c.tight ? Palette.warning : Palette.success,
                        title: c.station.name,
                        subtitle:
                            '${l.rideDocks(c.available)} · ${l.rideWalkToDestination(Fmt.duration(c.walk), plan.destinationLabel)}',
                        onTap: () => Navigator.pop(context, c.station.number),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
    if (chosen != null) ref.read(activePlanControllerProvider.notifier).moveArrival(chosen);
  }
}

/// Without a plan: the stations with free docks nearest to the user.
class _NearbyDocks extends ConsumerWidget {
  const _NearbyDocks({required this.stations});

  final List<Station> stations;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final here = ref.watch(userLocationProvider).value?.position;
    if (here == null) return const SizedBox.shrink();
    final near = arrivalCandidates(stations: stations, destination: here, count: 3);
    if (near.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.rideNearbyDocks.toUpperCase(), style: TextStyles.label),
        const SizedBox(height: Space.s),
        InfoList(
          children: [
            for (final c in near)
              InfoRow(
                icon: LucideIcons.mapPin,
                iconColor: c.tight ? Palette.warning : Palette.success,
                title: c.station.name,
                subtitle: '${l.rideDocks(c.available)} · ${Fmt.distance(c.metres)}',
                trailing: IconButton(
                  onPressed: () => openCyclingDirections(c.station.position, c.station.name),
                  icon: const Icon(LucideIcons.navigation, size: 20),
                  tooltip: l.rideDirections,
                ),
              ),
          ],
        ),
      ],
    );
  }
}
