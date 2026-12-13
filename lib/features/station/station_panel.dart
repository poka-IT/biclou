import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/error/failure.dart';
import '../../core/format.dart';
import '../../core/geo.dart';
import '../../core/log/log.dart';
import '../../data/stations/bike.dart';
import '../../data/stations/station.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/city.dart';
import '../../state/location.dart';
import '../../state/stations.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/availability.dart';
import '../../ui/widgets/chips.dart';
import '../../ui/widgets/failure_view.dart';
import '../../ui/widgets/layout.dart';
import '../account/bookmark_toggle.dart';
import '../ride/booking.dart';
import 'bike_tile.dart';

/// Summary of a station: name, figures, state, actions. Used in the map's
/// sheet and in the planner.
class StationSummary extends ConsumerWidget {
  const StationSummary({
    super.key,
    required this.contract,
    required this.station,
    required this.caption,
    this.showActions = true,
    this.trailing,
    this.equipment = true,
  });

  final String contract;
  final Station station;

  /// Why this station shows ("Station la plus proche"), over its name.
  final String? caption;
  final bool showActions;
  final Widget? trailing;

  /// Shows the equipment notes (bonus, overflow, card terminal) with the
  /// state warnings. The map's sheet on a short screen leaves them to
  /// [StationEquipment], under the bikes row: at rest it keeps what decides
  /// the main action.
  final bool equipment;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final here = ref.watch(userLocationProvider.select((v) => v.value?.position));
    final metres = here == null ? null : metresBetween(here, station.position);
    final s = station;
    final place = s.address.isEmpty
        ? l.stationNumber(s.number)
        : l.stationNumberAddress(s.number, s.address);
    // Short screens: tighter gaps between the blocks (isCompactScreen).
    final gap = isCompactScreen(context) ? Space.s : Space.m;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (caption case final c?) ...[
                    Text(c.toUpperCase(), style: TextStyles.label),
                    const SizedBox(height: 2),
                  ],
                  Text(
                    s.name,
                    style: TextStyles.section.copyWith(fontWeight: FontWeight.w800),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  // Walk, then where: one line, the address cut first.
                  Text.rich(
                    TextSpan(
                      children: [
                        if (metres != null) ...[
                          WidgetSpan(
                            alignment: PlaceholderAlignment.middle,
                            child: Padding(
                              padding: const EdgeInsets.only(right: Space.xs),
                              child: Icon(
                                LucideIcons.footprints,
                                size: 14,
                                color: Palette.brickLight,
                              ),
                            ),
                          ),
                          TextSpan(
                            text: l.walkChip(
                              Fmt.duration(walkingTime(metres)),
                              Fmt.distance(metres),
                            ),
                            style: TextStyle(
                              color: Palette.brickLight,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const TextSpan(text: '  ·  '),
                        ],
                        TextSpan(text: place),
                      ],
                    ),
                    style: TextStyles.secondary,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (showActions)
              BookmarkToggle(
                station: s.number,
                brand: ref.watch(currentContractProvider)?.displayName,
              ),
            ?trailing,
          ],
        ),
        SizedBox(height: gap),
        AvailabilityLine(
          mechanical: s.mechanical,
          electrical: s.electrical,
          docks: s.stands,
          dim: s.state != StationState.ok,
        ),
        const SizedBox(height: 6),
        CapacityBar(mechanical: s.mechanical, electrical: s.electrical, docks: s.stands, height: 5),
        ..._notes([..._stateNotes(l, s), if (equipment) ..._equipmentNotes(l, s)]),
        if (showActions) ...[
          SizedBox(height: gap),
          // One row: the main action, then the secondary ones, smaller and
          // without fill.
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: s.canRent && s.bikes > 0
                      ? () => context.push('/unlock/${s.number}')
                      : null,
                  icon: const Icon(LucideIcons.lockKeyholeOpen, size: 20),
                  // Short rather than cut beside "Y aller" and "Réserver".
                  label: FirstFitText([l.releaseBike, l.releaseBikeShort]),
                ),
              ),
              const SizedBox(width: Space.xs),
              StackedAction(
                icon: const Icon(LucideIcons.footprints),
                label: Text(l.goThere),
                onTap: () => openWalkingDirections(s),
              ),
              // Hidden where the city has no booking, or when no bike is free.
              if (s.canRent && s.bikes > 0)
                BookBikeAction(contract: contract, station: s, compact: true),
            ],
          ),
        ],
      ],
    );
  }
}

typedef _Note = (String, ChipTone, IconData);

/// What stops or limits renting and returning at [s] now.
List<_Note> _stateNotes(L10n l, Station s) => [
  ?switch (s.state) {
    StationState.closed => (l.stationClosed, ChipTone.danger, LucideIcons.circleX),
    StationState.maintenance => (l.stationMaintenance, ChipTone.warning, LucideIcons.triangleAlert),
    StationState.offline => (
      s.lastReport == null ? l.stationOffline : l.stationOfflineSince(Fmt.ago(s.lastReport!)),
      ChipTone.danger,
      LucideIcons.wifiOff,
    ),
    StationState.ok => null,
  },
  if (s.state == StationState.ok && !s.renting)
    (l.stationNoRent, ChipTone.warning, LucideIcons.triangleAlert),
  if (s.state == StationState.ok && !s.returning)
    (l.stationNoReturn, ChipTone.warning, LucideIcons.triangleAlert),
];

/// What the station offers beyond its docks.
List<_Note> _equipmentNotes(L10n l, Station s) => [
  if (s.bonus) (l.stationBonus, ChipTone.warning, LucideIcons.sparkles),
  if (s.hasOverflow) (l.stationOverflow, ChipTone.info, LucideIcons.squareParking),
  if (s.paymentTerminal) (l.stationTerminal, ChipTone.neutral, LucideIcons.creditCard),
];

List<Widget> _notes(List<_Note> notes) => notes.isEmpty
    ? const []
    : [
        const SizedBox(height: Space.s),
        Wrap(
          spacing: Space.s,
          runSpacing: Space.s,
          children: [for (final n in notes) StateChip(n.$1, tone: n.$2, icon: n.$3)],
        ),
      ];

/// The equipment notes of [station] alone, for the map's unfolded sheet on
/// a short screen (see [StationSummary.equipment]). Nothing without any.
class StationEquipment extends StatelessWidget {
  const StationEquipment({super.key, required this.station});

  final Station station;

  @override
  Widget build(BuildContext context) {
    final notes = _equipmentNotes(L10n.of(context), station);
    if (notes.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.s),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: _notes(notes)),
    );
  }
}

/// Opens the platform's map app with walking directions to [s]. On
/// Android, `geo:` first: any installed map app answers it (OsmAnd,
/// Organic Maps, Google Maps); the web page only when none does.
Future<void> openWalkingDirections(Station s) async {
  final lat = s.position.latitude;
  final lng = s.position.longitude;
  final apple = Uri.parse('https://maps.apple.com/?daddr=$lat,$lng&dirflg=w');
  final google = Uri.parse(
    'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng&travelmode=walking',
  );
  final geo = Uri.parse('geo:$lat,$lng?q=$lat,$lng(${Uri.encodeComponent(s.name)})');
  final candidates = defaultTargetPlatform == TargetPlatform.iOS ? [apple, google] : [geo, google];
  for (final uri in candidates) {
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        log.i('station', 'directions opened', {
          'station': s.number,
          'host': uri.hasAuthority ? uri.host : uri.scheme,
        });
        return;
      }
    } catch (e) {
      log.w('station', 'cannot open directions', data: {'uri': uri.scheme}, error: e);
    }
  }
}

/// Bikes docked at the station, best first, refreshed while visible.
///
/// With [actions], each bike is a [BikeTile]: drag right to release it,
/// drag left to book it, three dots for the list of its actions.
class StationBikes extends ConsumerWidget {
  const StationBikes({
    super.key,
    required this.contract,
    required this.station,
    this.onBike,
    this.actions = true,
  });

  final String contract;
  final Station station;
  final ValueChanged<Bike>? onBike;
  final bool actions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    if (actions) listenBookingOutcome(context, ref);
    final key = (contract: contract, station: station.number);
    final bikes = ref.watch(stationBikesProvider(key));
    final list = bikes.value;
    if (list == null) {
      if (bikes.hasError) {
        return FailureBanner(
          failure: AppFailure.from(bikes.error!),
          onRetry: () => ref.invalidate(stationBikesProvider(key)),
        );
      }
      return const Padding(
        padding: EdgeInsets.all(Space.xl),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final available =
        [
          for (final b in list)
            if (b.status == BikeStatus.available) b,
        ]..sort((a, b) {
          if (a.isFree != b.isFree) return a.isFree ? -1 : 1;
          return b.score.compareTo(a.score);
        });
    if (available.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.l),
        child: Text(l.bikesEmpty, style: TextStyles.body.copyWith(color: Palette.text2)),
      );
    }
    final best = available.firstWhere((b) => b.isFree, orElse: () => available.first);
    return Column(
      children: [
        if (bikes.hasError)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.s),
            child: Text(
              l.bikesStale,
              style: TextStyles.secondary.copyWith(color: Palette.electric),
            ),
          ),
        for (final b in available)
          Padding(
            // A refresh that reorders the bikes keeps each row (and a drag
            // in progress) with its bike.
            key: ValueKey(b.number),
            padding: const EdgeInsets.only(bottom: Space.s),
            child: actions
                ? BikeTile(
                    contract: contract,
                    station: station,
                    bike: b,
                    recommended: b == best && b.isFree,
                    onTap: onBike == null || !b.isFree ? null : () => onBike!(b),
                  )
                : BikeRow(
                    bike: b,
                    recommended: b == best && b.isFree,
                    onTap: onBike == null || !b.isFree ? null : () => onBike!(b),
                  ),
          ),
      ],
    );
  }
}

/// One bike: stand number, number, rating, battery, state.
class BikeRow extends StatelessWidget {
  const BikeRow({
    super.key,
    required this.bike,
    this.recommended = false,
    this.onTap,
    this.selected = false,
    this.trailing,
  });

  final Bike bike;
  final bool recommended;
  final bool selected;
  final VoidCallback? onTap;

  /// At the right edge, after the rating and the battery (the button of
  /// the bike's actions).
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final b = bike;
    final reviews = b.ratingCount == 0
        ? l.bikeNoReview
        : b.lastRatingAt == null
        ? l.bikeReviews(b.ratingCount)
        : l.bikeReviewsLast(b.ratingCount, Fmt.ago(b.lastRatingAt!));
    return AppCard(
      onTap: onTap,
      color: selected ? Palette.relief : Palette.card,
      padding: EdgeInsets.fromLTRB(
        Space.m,
        Space.m,
        trailing == null ? Space.m : Space.xs,
        Space.m,
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Palette.field,
              borderRadius: BorderRadius.circular(Radii.tile),
            ),
            child: Text(
              (b.standNumber ?? 0).toString().padLeft(2, '0'),
              style: TextStyles.figureSmall.copyWith(fontSize: 18),
              semanticsLabel: l.standNumber(b.standNumber ?? 0),
            ),
          ),
          const SizedBox(width: Space.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      b.isElectric ? LucideIcons.zap : LucideIcons.bike,
                      size: 16,
                      color: b.isElectric ? Palette.electric : Palette.mechanical,
                    ),
                    const SizedBox(width: 6),
                    Flexible(child: Text(l.bikeNumber(b.number), style: TextStyles.rowTitle)),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  reviews,
                  style: TextStyles.secondary,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (recommended || b.isReserved || b.checked || _lowBattery(b)) ...[
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      if (b.isReserved) StateChip(l.bikeReserved, tone: ChipTone.neutral),
                      if (recommended) StateChip(l.bikeRecommended, tone: ChipTone.brick),
                      if (b.checked) StateChip(l.bikeChecked, tone: ChipTone.success),
                      if (_lowBattery(b)) StateChip(l.batteryLow, tone: ChipTone.danger),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: Space.s),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (b.stars != null) _Stars(b.stars!),
              if (b.isElectric && b.battery != null) ...[
                const SizedBox(height: 6),
                _Battery(percent: b.battery!),
              ],
            ],
          ),
          if (trailing != null) ...[const SizedBox(width: Space.xs), trailing!],
        ],
      ),
    );
  }

  bool _lowBattery(Bike b) => b.isElectric && (b.battery ?? 100) < 20;
}

class _Stars extends StatelessWidget {
  const _Stars(this.stars);
  final int stars;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$stars / 3',
    excludeSemantics: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 3; i++)
          Icon(Icons.star_rounded, size: 18, color: i < stars ? Palette.electric : Palette.relief),
      ],
    ),
  );
}

class _Battery extends StatelessWidget {
  const _Battery({required this.percent});
  final int percent;

  @override
  Widget build(BuildContext context) {
    final color = percent < 20
        ? Palette.danger
        : percent < 50
        ? Palette.electric
        : Palette.success;
    final icon = percent < 20
        ? LucideIcons.batteryLow
        : percent < 70
        ? LucideIcons.batteryMedium
        : LucideIcons.batteryFull;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 4),
        Text(
          '$percent %',
          style: TextStyles.secondary.copyWith(
            color: color,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
