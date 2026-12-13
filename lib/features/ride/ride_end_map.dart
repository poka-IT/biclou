import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../data/geo/street_router.dart';
import '../../domain/ride_alerts.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/routing.dart';
import '../../ui/theme/tokens.dart';
import '../account/links.dart';
import '../map/base_map.dart';

/// OpenStreetMap's page for reporting a mistake in the map.
final _fixTheMap = Uri.parse('https://www.openstreetmap.org/fixthemap');

/// The ride just ended on a small still map: the departure station (take
/// colour) and the arrival (drop colour). The trip carries no track
/// (docs/api.md §6.3): the line is the street route between the two
/// stations (docs/api.md §11.3), said estimated under the map; straight
/// and dotted while it is not known. Docked where it was taken: one pin.
class RideEndMap extends ConsumerWidget {
  const RideEndMap({super.key, required this.route});

  /// Both stations known ([EndedRoute.from] and [EndedRoute.to]).
  final EndedRoute route;

  static const height = 180.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final from = route.from!;
    final to = route.to!;
    final StreetRoute? street = route.canRoute
        ? ref
              .watch(
                streetRouteProvider((mode: TravelMode.bike, from: from.position, to: to.position)),
              )
              .value
        : null;
    final points = route.sameStation ? [from.position] : [from.position, to.position];
    final caption = route.sameStation
        ? l.rideEndSameStation(from.name)
        : street == null
        ? l.rideEndRouteFrom(from.name)
        : l.rideEndRouteEstimated(from.name, Fmt.distance(street.metres));
    final creditStyle = TextStyles.secondary.copyWith(fontSize: 9, color: Palette.muted);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(Radii.card),
          child: SizedBox(
            height: height,
            child: Semantics(
              label: l.rideEndMapLabel,
              container: true,
              child: ExcludeSemantics(
                child: FlutterMap(
                  options: MapOptions(
                    initialCameraFit: points.length == 1
                        ? null
                        : CameraFit.coordinates(
                            coordinates: [...points, ...?street?.points],
                            padding: const EdgeInsets.all(36),
                            maxZoom: 17,
                          ),
                    initialCenter: points.first,
                    initialZoom: 16,
                    backgroundColor: Palette.background,
                    // A picture of the ride: the screen scrolls over it.
                    interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
                  ),
                  children: [
                    ...baseMapLayers(context, ref),
                    if (!route.sameStation)
                      PolylineLayer(
                        polylines: [
                          Polyline(
                            points: street?.points ?? points,
                            color: Palette.take,
                            strokeWidth: 5,
                            borderColor: Palette.background,
                            borderStrokeWidth: 2,
                            pattern: street == null
                                ? const StrokePattern.dotted()
                                : const StrokePattern.solid(),
                          ),
                        ],
                      ),
                    MarkerLayer(
                      markers: [
                        if (!route.sameStation)
                          Marker(
                            point: from.position,
                            width: 32,
                            height: 32,
                            child: const _Pin(departure: true),
                          ),
                        Marker(
                          point: to.position,
                          width: 32,
                          height: 32,
                          child: const _Pin(departure: false),
                        ),
                      ],
                    ),
                    Align(
                      alignment: Alignment.bottomLeft,
                      child: Padding(
                        padding: const EdgeInsets.only(left: Space.s, bottom: Space.xs),
                        child: Text(
                          street == null
                              ? baseMapCredit(l, ref)
                              : l.planMapCredits(baseMapCredit(l, ref)),
                          style: creditStyle,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: Space.s),
        Row(
          children: [
            Expanded(child: Text(caption, style: TextStyles.secondary)),
            // The routing service asks for it (docs/api.md §11.3).
            if (street != null)
              Semantics(
                link: true,
                child: InkWell(
                  onTap: () => openExternal(context, _fixTheMap),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: Space.touch),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: Space.s),
                      child: Center(
                        widthFactor: 1,
                        heightFactor: 1,
                        child: Text(
                          l.planFixTheMap,
                          style: TextStyles.secondary.copyWith(
                            color: Palette.muted,
                            decoration: TextDecoration.underline,
                            decorationColor: Palette.muted,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// A round station badge in its role's colour: where the bike was taken,
/// or where it was left.
class _Pin extends StatelessWidget {
  const _Pin({required this.departure});

  final bool departure;

  @override
  Widget build(BuildContext context) {
    final fill = departure ? Palette.take : Palette.drop;
    final icon = departure ? LucideIcons.bike : LucideIcons.check;
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: fill,
        border: Border.all(color: Palette.background, width: 2.5),
        boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 6, offset: Offset(0, 2))],
      ),
      child: Center(child: Icon(icon, size: 16, color: Palette.background)),
    );
  }
}
