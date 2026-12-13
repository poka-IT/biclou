import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/error/failure.dart';
import '../../core/format.dart';
import '../../core/geo.dart';
import '../../data/stations/station.dart';
import '../../domain/docking.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/environment.dart';
import '../../state/location.dart';
import '../../state/plan.dart';
import '../../state/stations.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/chips.dart';
import '../ride/ride_widgets.dart' show openCyclingDirections;
import 'map_state.dart';

/// The sheet of the map during a ride: where to leave the bike.
///
/// With a planned arrival, its live docks and a way to the ride screen,
/// which proposes another station when it fills up. Without one, the
/// closest station stays pinned as the rider moves, with its free docks,
/// and, when it cannot take the bike, the closest one that can.
class RideDockingPanel extends ConsumerWidget {
  const RideDockingPanel({super.key, required this.contract, required this.onStation});

  final String contract;

  /// Shows a station on the map.
  final ValueChanged<Station> onStation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final plan = ref.watch(activePlanControllerProvider);
    final view = ref.watch(stationsProvider(contract));
    final hint = ref.watch(rideDockingProvider(contract));
    final location = ref.watch(userLocationProvider);

    final planned = plan != null && plan.contract == contract
        ? view.byNumber(plan.arrivalStation)
        : null;
    final here = location.value?.position;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.mapDockTitle, style: TextStyles.section),
        const SizedBox(height: Space.m),
        if (planned != null)
          _DockCard(
            caption: l.mapDockPlanned(planned.name),
            near: here == null
                ? null
                : NearbyStation(planned, metresBetween(here, planned.position)),
            station: planned,
            onTap: () => context.push('/ride'),
            action: (l.mapDockOpenRide, LucideIcons.route, () => context.push('/ride')),
          )
        else if (hint == null)
          _NoFix(failure: location.hasError ? AppFailure.from(location.error!) : null)
        else ...[
          if (hint.nearest case final n?)
            _DockCard(
              caption: hint.arriving ? l.mapDockArriving : l.mapDockNearest,
              near: n,
              station: n.station,
              onTap: () => onStation(n.station),
              action: hint.nearestTakesBike
                  ? (
                      l.rideDirections,
                      LucideIcons.navigation,
                      () => openCyclingDirections(n.station.position, n.station.name),
                    )
                  : null,
            ),
          if (hint.dockingHere) ...[
            const SizedBox(height: Space.m),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(LucideIcons.circleCheck, size: 20, color: Palette.success),
                const SizedBox(width: Space.s),
                Expanded(child: Text(l.rideDockHint, style: TextStyles.body)),
              ],
            ),
          ],
          if (!hint.nearestTakesBike) ...[
            const SizedBox(height: Space.m),
            if (hint.nearestFree case final f?)
              _DockCard(
                caption: l.mapDockNearestFree,
                near: f,
                station: f.station,
                highlight: true,
                onTap: () => onStation(f.station),
                action: (
                  l.rideDirections,
                  LucideIcons.navigation,
                  () => openCyclingDirections(f.station.position, f.station.name),
                ),
              )
            else
              Text(l.mapDockNone, style: TextStyles.body.copyWith(color: Palette.text2)),
          ],
          const SizedBox(height: Space.l),
          OutlinedButton.icon(
            onPressed: () => context.push('/plan'),
            icon: const Icon(LucideIcons.flag, size: 18),
            label: Text(l.mapDockSetDestination),
          ),
        ],
      ],
    );
  }
}

class _DockCard extends StatelessWidget {
  const _DockCard({
    required this.caption,
    required this.near,
    required this.station,
    required this.onTap,
    this.action,
    this.highlight = false,
  });

  final String caption;
  final NearbyStation? near;
  final Station station;
  final VoidCallback onTap;
  final (String, IconData, VoidCallback)? action;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final s = station;
    final takes = s.canReturn;
    final docks = s.stands;
    final color = !takes || docks == 0
        ? Palette.danger
        : isTight(s)
        ? Palette.warning
        : Palette.success;
    final metres = near?.metres;
    return AppCard(
      color: highlight ? Palette.docks.withValues(alpha: 0.10) : null,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(caption.toUpperCase(), style: TextStyles.label),
          const SizedBox(height: Space.s),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.name,
                      style: TextStyles.section,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (metres != null) ...[
                      const SizedBox(height: Space.xs),
                      Text(
                        l.mapDockRide(Fmt.duration(rideTime(near!)), Fmt.distance(metres)),
                        style: TextStyles.secondary,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: Space.m),
              Semantics(
                label: !takes ? l.mapDockClosed : l.rideDocks(docks),
                excludeSemantics: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('$docks', style: TextStyles.figure.copyWith(color: color)),
                    Text(l.filterDocks, style: TextStyles.secondary),
                  ],
                ),
              ),
            ],
          ),
          if (!takes || docks == 0 || isTight(s)) ...[
            const SizedBox(height: Space.s),
            StateChip(
              !takes
                  ? l.mapDockClosed
                  : docks == 0
                  ? l.mapDockFull
                  : l.mapDockTight,
              tone: !takes || docks == 0 ? ChipTone.danger : ChipTone.warning,
              icon: LucideIcons.squareParking,
            ),
          ],
          if (action case (final label, final icon, final run)?) ...[
            const SizedBox(height: Space.m),
            FilledButton.icon(onPressed: run, icon: Icon(icon, size: 18), label: Text(label)),
          ],
        ],
      ),
    );
  }
}

class _NoFix extends ConsumerWidget {
  const _NoFix({required this.failure});

  final AppFailure? failure;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l.mapDockNoFix, style: TextStyles.body.copyWith(color: Palette.text2)),
        if (failure != null) ...[
          const SizedBox(height: Space.m),
          OutlinedButton.icon(
            onPressed: () async {
              await ref.read(locationSourceProvider).openSettingsFor(failure!.code);
              ref.invalidate(userLocationProvider);
            },
            icon: const Icon(LucideIcons.locateFixed, size: 18),
            label: Text(l.enableLocation),
          ),
        ],
      ],
    );
  }
}
