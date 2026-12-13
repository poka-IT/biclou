import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../data/geo/street_router.dart';
import '../../domain/planner.dart';
import '../../domain/stations_view.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/city.dart';
import '../../state/environment.dart';
import '../../state/location.dart';
import '../../state/planner.dart';
import '../../state/routing.dart';
import '../../state/stations.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/failure_view.dart';
import '../../ui/widgets/layout.dart';
import '../ride/unlock_screen.dart' show unlockPath;
import 'plan_map.dart';
import 'plan_widgets.dart';

/// "Votre trajet": the map with the routes along the streets, one tile for
/// the station where the user takes a bike (the nearest, preselected), one
/// for the stations near the destination (the nearest preselected), and a
/// single button that opens the rental screen of the departure station.
class PlanRouteScreen extends ConsumerWidget {
  const PlanRouteScreen({super.key, required this.contract});

  final String contract;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final status = ref.watch(tripPlanProvider(contract));
    final brand = ref.watch(currentContractProvider)?.displayName;
    void back() => context.canPop() ? context.pop() : context.go('/plan');

    if (status is PlanReady) return _Ready(contract: contract, ready: status, onBack: back);

    final Widget body = switch (status) {
      PlanNeedsDestination() => EmptyState(
        icon: LucideIcons.mapPinned,
        title: l.planEmptyTitle,
        body: l.planEmptyBody,
      ),
      PlanLocating() => _Waiting(text: l.locating),
      PlanLoadingStations() => _Waiting(text: l.planLoadingStations),
      PlanLocationFailed(:final failure) => FailureView(
        failure: failure,
        action: OutlinedButton.icon(
          onPressed: () async {
            await ref.read(locationSourceProvider).openSettingsFor(failure.code);
            ref.invalidate(userLocationProvider);
          },
          icon: const Icon(LucideIcons.locateFixed, size: 18),
          label: Text(l.enableLocation),
        ),
      ),
      PlanStationsFailed(:final failure) => FailureView(
        failure: failure,
        brand: brand,
        onRetry: () {
          ref.invalidate(networkCatalogProvider(contract));
          ref.invalidate(liveFeedProvider(contract));
        },
      ),
      PlanReady() => const SizedBox.shrink(),
    };
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ScreenHeader(
              title: l.planRouteTitle,
              onLeading: back,
              leadingIcon: LucideIcons.chevronLeft,
              leadingTooltip: l.planBack,
            ),
            Expanded(child: Center(child: body)),
          ],
        ),
      ),
    );
  }
}

class _Waiting extends StatelessWidget {
  const _Waiting({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      const CircularProgressIndicator(),
      const SizedBox(height: Space.l),
      Text(text, style: TextStyles.body.copyWith(color: Palette.text2)),
    ],
  );
}

/// The three legs of the plan, ride first: the server takes one request a
/// second, and the ride is the line that matters most.
({RouteLeg? ride, RouteLeg? walkTo, RouteLeg? walkFrom}) planLegs(PlanReady r) {
  final d = r.plan.departure?.station.position;
  final a = r.plan.arrival?.station.position;
  return (
    ride: d == null || a == null ? null : (mode: TravelMode.bike, from: d, to: a),
    walkTo: d == null ? null : (mode: TravelMode.foot, from: routePoint(r.from), to: d),
    walkFrom: a == null ? null : (mode: TravelMode.foot, from: a, to: routePoint(r.to)),
  );
}

class _Ready extends ConsumerWidget {
  const _Ready({required this.contract, required this.ready, required this.onBack});

  final String contract;
  final PlanReady ready;
  final VoidCallback onBack;

  void _go(BuildContext context, WidgetRef ref) {
    final planner = ref.read(plannerProvider.notifier);
    if (!planner.start(contract, ready)) return;
    final s = ref.read(plannerProvider);
    context.push(unlockPath(ready.plan.departure!.station.number, kind: s.bike, riders: s.riders));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final choice = ref.watch(plannerProvider.select((s) => (bike: s.bike, riders: s.riders)));
    final planner = ref.read(plannerProvider.notifier);
    final plan = ready.plan;
    final legs = planLegs(ready);
    StreetRoute? routed(RouteLeg? leg) =>
        leg == null ? null : ref.watch(streetRouteProvider(leg)).value;
    final ride = routed(legs.ride);
    final walkTo = routed(legs.walkTo);
    final walkFrom = routed(legs.walkFrom);

    final media = MediaQuery.of(context);
    final mapHeight = media.size.height * 0.38;
    const overlap = 28.0;
    final canGo = plan.departure != null && plan.arrival != null;

    return Scaffold(
      body: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: mapHeight + overlap,
            child: PlanMap(
              from: ready.from,
              to: ready.to,
              plan: plan,
              bike: choice.bike,
              fromHere: ready.fromHere,
              walkTo: walkTo,
              ride: ride,
              walkFrom: walkFrom,
              padding: EdgeInsets.only(top: media.padding.top + Space.touch, bottom: overlap),
            ),
          ),
          Positioned(
            top: media.padding.top + Space.m,
            left: Space.page,
            child: RoundIconButton(
              icon: LucideIcons.chevronLeft,
              tooltip: l.planBack,
              onTap: onBack,
            ),
          ),
          Positioned(
            top: mapHeight,
            left: 0,
            right: 0,
            bottom: 0,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Palette.sheet,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(overlap)),
                boxShadow: [
                  BoxShadow(color: Palette.shadow, blurRadius: 24, offset: const Offset(0, -4)),
                ],
              ),
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  Space.page,
                  Space.xl,
                  Space.page,
                  110 + media.padding.bottom,
                ),
                children: [
                  _Summary(
                    ready: ready,
                    total: plan.totalWith(
                      walkTo: walkTo?.duration,
                      ride: ride?.duration,
                      walkFrom: walkFrom?.duration,
                    ),
                  ),
                  const SizedBox(height: Space.l),
                  Row(
                    children: [
                      Expanded(
                        child: BikeChoiceBar(
                          value: choice.bike,
                          onChanged: planner.setBike,
                          compact: true,
                        ),
                      ),
                      const SizedBox(width: Space.s),
                      RidersStepper(value: choice.riders, onChanged: planner.setRiders),
                    ],
                  ),
                  const SizedBox(height: Space.l),
                  _DepartureTile(
                    plan: plan,
                    bike: choice.bike,
                    riders: choice.riders,
                    walk: walkTo?.duration,
                    onPick: planner.pickDeparture,
                    onAnyBike: () => planner.setBike(BikeChoice.any),
                  ),
                  const SizedBox(height: Space.m),
                  _ArrivalTile(plan: plan, riders: choice.riders, onPick: planner.pickArrival),
                  if (_stale(ready.dataAt))
                    Padding(
                      padding: const EdgeInsets.only(top: Space.l),
                      child: Text(
                        l.planDataAge(Fmt.time(ready.dataAt!)),
                        style: TextStyles.secondary.copyWith(color: Palette.warning),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Palette.sheet.withValues(alpha: 0), Palette.sheet],
                  stops: const [0, 0.35],
                ),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(Space.page, Space.xl, Space.page, Space.l),
                  child: Semantics(
                    hint: l.planGoHint,
                    child: FilledButton.icon(
                      onPressed: canGo ? () => _go(context, ref) : null,
                      icon: const Icon(LucideIcons.bike, size: 20),
                      label: Text(
                        choice.riders > 1 ? l.planChooseBikes(choice.riders) : l.planChooseBike,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  bool _stale(DateTime? at) => at != null && clock.now().difference(at) > StationsView.staleAfter;
}

/// Door-to-door time, arrival time and destination, on two lines. When
/// walking is as fast, says so in one line.
class _Summary extends StatelessWidget {
  const _Summary({required this.ready, required this.total});

  final PlanReady ready;
  final Duration? total;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final t = total;
    final walk = ready.plan.walkOnly;
    final walkFaster = t == null || walk <= t;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (t != null)
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(Fmt.duration(t), style: TextStyles.figure),
              const SizedBox(width: Space.s),
              Flexible(
                child: Text(
                  l.planArrivalAt(Fmt.time(clock.now().add(t))),
                  style: TextStyles.body.copyWith(color: Palette.text2),
                ),
              ),
            ],
          ),
        const SizedBox(height: Space.xs),
        Row(
          children: [
            Icon(LucideIcons.flag, size: 16, color: Palette.drop),
            const SizedBox(width: Space.s),
            Expanded(
              child: Text(
                ready.destination.label,
                style: TextStyles.bodyStrong,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        if (walkFaster) ...[
          const SizedBox(height: Space.xs),
          Row(
            children: [
              Icon(LucideIcons.footprints, size: 16, color: Palette.success),
              const SizedBox(width: Space.s),
              Expanded(
                child: Text(
                  l.planWalkFaster(Fmt.duration(walk)),
                  style: TextStyles.secondary.copyWith(color: Palette.success),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// A tile in the colour of its role: a tinted round icon and a short label,
/// then its content.
class _RoleTile extends StatelessWidget {
  const _RoleTile({
    required this.icon,
    required this.label,
    required this.accent,
    required this.tint,
    required this.children,
  });

  final IconData icon;
  final String label;
  final Color accent;
  final Color tint;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: label,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Palette.card,
          borderRadius: BorderRadius.circular(Radii.card),
          border: Border.all(color: accent.withValues(alpha: 0.45)),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Space.l, Space.m, Space.l, Space.s),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ExcludeSemantics(
                child: Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(color: tint, shape: BoxShape.circle),
                      child: Icon(icon, size: 16, color: accent),
                    ),
                    const SizedBox(width: Space.s),
                    Text(label.toUpperCase(), style: TextStyles.label.copyWith(color: accent)),
                  ],
                ),
              ),
              const SizedBox(height: Space.xs),
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}

/// One station of a tile: a radio mark, the name and the walk, the count
/// that matters at this end.
class _StationOption extends StatelessWidget {
  const _StationOption({
    required this.stop,
    required this.selected,
    required this.accent,
    required this.caption,
    required this.tightNote,
    required this.walk,
    this.onTap,
  });

  final PlanStop stop;
  final bool selected;
  final Color accent;
  final String caption;

  /// Why a station with little margin is risky, behind its warning mark.
  final String tightNote;

  /// Along the streets when routed, else the estimate.
  final Duration walk;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final s = stop.station;
    return Semantics(
      selected: selected,
      button: onTap != null,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Radii.tile),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: Space.s),
            child: Row(
              children: [
                Icon(
                  selected ? LucideIcons.circleDot : LucideIcons.circle,
                  size: 20,
                  color: selected ? accent : Palette.muted,
                ),
                const SizedBox(width: Space.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.name,
                        style: selected
                            ? TextStyles.rowTitle
                            : TextStyles.rowTitle.copyWith(color: Palette.text2),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        l.planWalk(Fmt.duration(walk), Fmt.distance(stop.metres)),
                        style: TextStyles.secondary,
                        maxLines: 1,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: Space.s),
                if (stop.tight) ...[
                  Tooltip(
                    message: tightNote,
                    child: Icon(LucideIcons.triangleAlert, size: 16, color: Palette.warning),
                  ),
                  const SizedBox(width: Space.xs),
                ],
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${stop.available}',
                      style: TextStyles.figureSmall.copyWith(
                        color: selected ? accent : Palette.text2,
                      ),
                    ),
                    Text(caption, style: TextStyles.secondary),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

String _bikesCaption(L10n l, BikeChoice bike, int n) => switch (bike) {
  BikeChoice.any => l.planBikesCaption(n),
  BikeChoice.electric => l.planElectricCaption(n),
  BikeChoice.mechanical => l.planMechanicalCaption(n),
};

/// "Prendre un vélo": the nearest station with a bike for each rider,
/// selected; the two next ones on demand.
class _DepartureTile extends StatefulWidget {
  const _DepartureTile({
    required this.plan,
    required this.bike,
    required this.riders,
    required this.walk,
    required this.onPick,
    required this.onAnyBike,
  });

  final TripPlan plan;
  final BikeChoice bike;
  final int riders;

  /// The walk to the selected station along the streets, when routed.
  final Duration? walk;
  final ValueChanged<int> onPick;
  final VoidCallback onAnyBike;

  @override
  State<_DepartureTile> createState() => _DepartureTileState();
}

class _DepartureTileState extends State<_DepartureTile> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final plan = widget.plan;
    final dep = plan.departure;
    final others = plan.otherDepartures;
    return _RoleTile(
      icon: LucideIcons.bike,
      label: l.planTakeLabel,
      accent: Palette.take,
      tint: Palette.takeTint,
      children: [
        if (dep == null)
          _Problem(
            title: widget.riders > 1
                ? l.planNoBikesGroupTitle(widget.riders)
                : l.planNoBikesTitle(widget.bike.name),
            body: l.planNoBikesBody,
            action: widget.bike == BikeChoice.any
                ? null
                : TextButton(onPressed: widget.onAnyBike, child: Text(l.planNoBikesOtherKind)),
          )
        else ...[
          _StationOption(
            stop: dep,
            selected: true,
            accent: Palette.take,
            caption: _bikesCaption(l, widget.bike, dep.available),
            tightNote: l.planTightBikes,
            walk: widget.walk ?? dep.walk,
          ),
          if (_open)
            for (final s in others)
              _StationOption(
                stop: s,
                selected: false,
                accent: Palette.take,
                caption: _bikesCaption(l, widget.bike, s.available),
                tightNote: l.planTightBikes,
                walk: s.walk,
                onTap: () {
                  setState(() => _open = false);
                  widget.onPick(s.station.number);
                },
              )
          else if (others.isNotEmpty)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => setState(() => _open = true),
                child: Text(l.planOtherStations(others.length)),
              ),
            ),
        ],
      ],
    );
  }
}

/// "Déposer le vélo": the stations nearest to the destination with a dock
/// for each rider, nearest first, the chosen one marked.
class _ArrivalTile extends StatelessWidget {
  const _ArrivalTile({required this.plan, required this.riders, required this.onPick});

  final TripPlan plan;
  final int riders;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final arr = plan.arrival;
    final stops = [?arr, ...plan.otherArrivals]..sort((a, b) => a.metres.compareTo(b.metres));
    return _RoleTile(
      icon: LucideIcons.squareParking,
      label: l.planDropLabel,
      accent: Palette.drop,
      tint: Palette.dropTint,
      children: [
        if (arr == null)
          _Problem(
            title: riders > 1 ? l.planNoDocksGroupTitle(riders) : l.planNoDocksTitle,
            body: l.planNoDocksBody,
          )
        else
          for (final s in stops)
            _StationOption(
              stop: s,
              selected: s.station.number == arr.station.number,
              accent: Palette.drop,
              caption: l.planDocksCaption(s.available),
              tightNote: l.planTightDocks,
              walk: s.walk,
              onTap: s.station.number == arr.station.number
                  ? null
                  : () => onPick(s.station.number),
            ),
      ],
    );
  }
}

class _Problem extends StatelessWidget {
  const _Problem({required this.title, required this.body, this.action});

  final String title;
  final String body;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: Space.s),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: TextStyles.bodyStrong.copyWith(color: Palette.danger)),
        const SizedBox(height: Space.xs),
        Text(body, style: TextStyles.secondary),
        ?action,
      ],
    ),
  );
}
