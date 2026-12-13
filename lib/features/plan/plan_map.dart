import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart' show LatLng;
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/geo/street_router.dart';
import '../../domain/planner.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/theme/tokens.dart';
import '../account/links.dart';
import '../map/base_map.dart';

final _creditStyle = TextStyles.secondary.copyWith(fontSize: 9, color: Palette.muted);

/// OpenStreetMap's page for reporting a mistake in the map.
final _fixTheMap = Uri.parse('https://www.openstreetmap.org/fixthemap');

/// The trip on a small map: the start (the user or the chosen origin), the
/// departure station with its bikes (take colour), the arrival station with
/// its docks and the destination (drop colour). Walks are dotted, the ride
/// a solid line, both along the streets once routed ([walkTo], [ride],
/// [walkFrom]); a leg not routed yet, or whose routing failed, is drawn
/// straight.
class PlanMap extends ConsumerWidget {
  const PlanMap({
    super.key,
    required this.from,
    required this.to,
    required this.plan,
    required this.bike,
    required this.fromHere,
    this.walkTo,
    this.ride,
    this.walkFrom,
    this.padding = EdgeInsets.zero,
  });

  final LatLng from;
  final LatLng to;
  final TripPlan plan;
  final BikeChoice bike;
  final bool fromHere;
  final StreetRoute? walkTo;
  final StreetRoute? ride;
  final StreetRoute? walkFrom;

  /// Room kept free around the points (header, sheet).
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final dep = plan.departure?.station.position;
    final arr = plan.arrival?.station.position;
    final points = [from, ?dep, ?arr, to];
    final routed = walkTo != null || ride != null || walkFrom != null;
    List<LatLng> line(StreetRoute? route, LatLng a, LatLng b) => route?.points ?? [a, b];
    return Semantics(
      label: l.planMapLabel,
      container: true,
      child: ExcludeSemantics(
        child: FlutterMap(
          // A new pair of stations frames the map again.
          key: ValueKey(
            '${plan.departure?.station.number}-${plan.arrival?.station.number}-${to.latitude}',
          ),
          options: MapOptions(
            initialCameraFit: CameraFit.coordinates(
              coordinates: points,
              padding: padding + const EdgeInsets.all(48),
              maxZoom: 17,
            ),
            minZoom: 10,
            maxZoom: 19,
            backgroundColor: Palette.background,
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
            ),
          ),
          children: [
            ...baseMapLayers(context, ref),
            PolylineLayer(
              polylines: [
                if (dep != null && arr != null)
                  Polyline(
                    points: line(ride, dep, arr),
                    color: Palette.take,
                    strokeWidth: 5,
                    borderColor: Palette.background,
                    borderStrokeWidth: 2,
                  ),
                if (dep != null)
                  Polyline(
                    points: line(walkTo, from, dep),
                    color: Palette.text,
                    strokeWidth: 4,
                    pattern: const StrokePattern.dotted(),
                  ),
                if (arr != null)
                  Polyline(
                    points: line(walkFrom, arr, to),
                    color: Palette.drop,
                    strokeWidth: 4,
                    pattern: const StrokePattern.dotted(),
                  ),
                if (dep == null || arr == null)
                  Polyline(
                    points: [from, to],
                    color: Palette.text2,
                    strokeWidth: 3,
                    pattern: const StrokePattern.dotted(),
                  ),
              ],
            ),
            MarkerLayer(
              markers: [
                if (arr != null)
                  Marker(
                    point: arr,
                    width: 72,
                    height: _Pin.height,
                    alignment: Alignment.topCenter,
                    child: _Pin(
                      count: plan.arrival!.available,
                      fill: Palette.drop,
                      border: Palette.drop,
                      text: Palette.background,
                    ),
                  ),
                if (dep != null)
                  Marker(
                    point: dep,
                    width: 72,
                    height: _Pin.height,
                    alignment: Alignment.topCenter,
                    child: _Pin(
                      count: plan.departure!.available,
                      fill: Palette.take,
                      border: Palette.take,
                      text: Palette.ink,
                      icon: switch (bike) {
                        BikeChoice.electric => LucideIcons.zap,
                        BikeChoice.mechanical => LucideIcons.bike,
                        BikeChoice.any => null,
                      },
                    ),
                  ),
                Marker(
                  point: from,
                  width: 40,
                  height: 40,
                  child: _Start(here: fromHere),
                ),
                // Last, over the pins: the arrival station is the one
                // closest to the destination, often a few metres away.
                // Centred on the point, it covers the tip of a pin, never
                // its count.
                Marker(
                  key: const Key('plan.destination'),
                  point: to,
                  width: 32,
                  height: 32,
                  child: const _Destination(),
                ),
              ],
            ),
            // Above what covers the bottom of the map (the sheet), so that
            // the credits stay visible.
            Align(
              alignment: Alignment.bottomLeft,
              child: Padding(
                padding: EdgeInsets.only(left: Space.xs, bottom: padding.bottom),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        routed ? l.planMapCredits(baseMapCredit(l, ref)) : baseMapCredit(l, ref),
                        style: _creditStyle,
                      ),
                    ),
                    // The routing service asks for it (docs/api.md §11.3).
                    if (routed)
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
                                  style: _creditStyle.copyWith(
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
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A count bubble with a tail on the station (as on the main map).
class _Pin extends StatelessWidget {
  const _Pin({
    required this.count,
    required this.fill,
    required this.border,
    required this.text,
    this.icon,
  });

  final int count;
  final Color fill;
  final Color border;
  final Color text;
  final IconData? icon;

  /// Bubble plus tail: the marker's exact height, so that the tip of the
  /// tail sits on the station.
  static const height = 48.0;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          height: 40,
          constraints: const BoxConstraints(minWidth: 44),
          padding: const EdgeInsets.symmetric(horizontal: Space.s),
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(Radii.action),
            border: Border.all(color: border, width: 2),
            boxShadow: const [
              BoxShadow(color: Color(0x66000000), blurRadius: 6, offset: Offset(0, 2)),
            ],
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$count',
                  style: TextStyles.figureSmall.copyWith(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: text,
                  ),
                ),
                if (icon != null) ...[const SizedBox(width: 2), Icon(icon, size: 14, color: text)],
              ],
            ),
          ),
        ),
        CustomPaint(size: const Size(14, 8), painter: _Tail(border)),
      ],
    );
  }
}

class _Tail extends CustomPainter {
  _Tail(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_Tail old) => old.color != color;
}

/// The destination: a flag in a round badge.
class _Destination extends StatelessWidget {
  const _Destination();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Palette.background,
        border: Border.all(color: Palette.drop, width: 2.5),
        boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 6, offset: Offset(0, 2))],
      ),
      child: const Center(child: Icon(LucideIcons.flag, size: 16, color: Palette.drop)),
    );
  }
}

/// The start: the user's dot, or a ring for a chosen origin.
class _Start extends StatelessWidget {
  const _Start({required this.here});

  final bool here;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: here ? Palette.text.withValues(alpha: 0.12) : Colors.transparent,
      ),
      child: Center(
        child: Container(
          width: 18,
          height: 18,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: here ? Palette.text : Palette.background,
            border: Border.all(color: here ? Palette.background : Palette.text, width: 4),
          ),
        ),
      ),
    );
  }
}
