import 'package:flutter_map/flutter_map.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/stations/station.dart';
import '../../domain/map_declutter.dart';
import '../../domain/map_filter.dart';
import '../../ui/theme/tokens.dart';

/// Below this zoom, stations are drawn as dots: numbers would overlap.
const bubbleZoom = 14.2;

/// How far a count bubble reaches above its station: the selected bubble
/// and its bonus badge, the tail's tip on the station.
const bubbleMarkerHeight = 58.0;

Color filterColor(MapFilter f) => switch (f) {
  MapFilter.bikes || MapFilter.terminal => Palette.mechanical,
  MapFilter.electric => Palette.electric,
  MapFilter.docks => Palette.docks,
};

/// The colour of a station's pin: the filter's, the electric one when
/// every bike it counts is electric.
Color pinColor(MapFilter f, Station s) => f.electricOnly(s) ? Palette.electric : filterColor(f);

/// Station pins, as count bubbles when zoomed in and dots when zoomed out.
class StationMarkersLayer extends StatelessWidget {
  const StationMarkersLayer({
    super.key,
    required this.stations,
    required this.filter,
    required this.selected,
    required this.onTap,
  });

  final List<Station> stations;
  final MapFilter filter;
  final int? selected;
  final ValueChanged<Station> onTap;

  @override
  Widget build(BuildContext context) {
    final camera = MapCamera.of(context);
    final ordered = byPinPriority(stations.where(filter.shows), filter, selected: selected);
    // A bubble where it has room, a dot elsewhere: counts never overlap,
    // and zooming in turns dots into bubbles.
    final roomy = camera.zoom < bubbleZoom
        ? {?selected}
        : pinsWithRoom(
            [
              for (final s in ordered)
                if (camera.latLngToScreenOffset(s.position) case final o)
                  (id: s.number, x: o.dx, y: o.dy),
            ],
            width: _bubbleRoom.width,
            height: _bubbleRoom.height,
          );
    final dots = [
      for (final s in ordered)
        if (!roomy.contains(s.number)) s,
    ];
    // Bubbles above dots, the most useful above the others, the selected
    // one above all.
    final bubbles = [
      for (final s in ordered.reversed)
        if (roomy.contains(s.number)) s,
    ];
    return MarkerLayer(
      rotate: false,
      markers: [
        for (final s in dots)
          Marker(
            key: ValueKey('d${s.number}'),
            point: s.position,
            width: 22,
            height: 22,
            child: _Dot(station: s, filter: filter, onTap: () => onTap(s)),
          ),
        for (final s in bubbles)
          Marker(
            key: ValueKey('b${s.number}'),
            point: s.position,
            width: 64,
            height: bubbleMarkerHeight,
            alignment: Alignment.topCenter,
            child: StationBubble(
              station: s,
              filter: filter,
              selected: s.number == selected,
              onTap: () => onTap(s),
            ),
          ),
      ],
    );
  }
}

/// The room a bubble takes on screen: its 42 × 40 drawing and a small gap.
const _bubbleRoom = Size(46, 44);

class StationBubble extends StatelessWidget {
  const StationBubble({
    super.key,
    required this.station,
    required this.filter,
    required this.selected,
    required this.onTap,
  });

  final Station station;
  final MapFilter filter;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final state = station.state;
    final count = filter.countFor(station);
    final unavailable = state == StationState.closed || state == StationState.maintenance;
    final usable = filter.usable(station);
    final Color fill = selected ? Palette.brick : Palette.card;
    final Color textColor = selected
        ? Palette.ink
        : !usable
        ? Palette.muted
        : pinColor(filter, station);
    final label = unavailable ? '' : '$count';
    return Semantics(
      button: true,
      label: '${station.name}, $count',
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            // The tail's tip sits on the marker's bottom edge, i.e. on the
            // station's coordinates.
            Positioned(
              bottom: 0,
              child: CustomPaint(
                painter: _BubblePainter(
                  fill: fill,
                  border: selected ? Palette.brick : Palette.relief,
                ),
                child: SizedBox(
                  width: selected ? 50 : 42,
                  height: selected ? 46 : 40,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Center(
                      child: unavailable
                          ? Icon(
                              LucideIcons.x,
                              size: 16,
                              color: selected ? Palette.ink : Palette.muted,
                            )
                          : Text(
                              label,
                              style: TextStyle(
                                fontFamily: Fonts.display,
                                fontWeight: FontWeight.w800,
                                fontSize: selected ? 19 : 16,
                                color: textColor,
                                fontFeatures: const [FontFeature.tabularFigures()],
                              ),
                            ),
                    ),
                  ),
                ),
              ),
            ),
            if (station.bonus && !unavailable)
              Positioned(
                top: 0,
                right: 2,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(
                    color: Palette.electric,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    '+pts',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: Palette.electricInk,
                    ),
                  ),
                ),
              ),
            if (state == StationState.offline)
              Positioned(
                top: 2,
                left: 4,
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(color: Palette.relief, shape: BoxShape.circle),
                  child: Icon(LucideIcons.wifiOff, size: 10, color: Palette.danger),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.station, required this.filter, required this.onTap});

  final Station station;
  final MapFilter filter;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final usable = filter.usable(station);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Center(
        child: Container(
          width: usable ? 11 : 8,
          height: usable ? 11 : 8,
          decoration: BoxDecoration(
            color: usable ? pinColor(filter, station) : Palette.muted.withValues(alpha: 0.6),
            shape: BoxShape.circle,
            border: Border.all(color: Palette.background, width: 1.5),
          ),
        ),
      ),
    );
  }
}

/// A rounded bubble with a small tail pointing down at the station.
class _BubblePainter extends CustomPainter {
  _BubblePainter({required this.fill, required this.border});

  final Color fill;
  final Color border;

  @override
  void paint(Canvas canvas, Size size) {
    const tail = 7.0;
    final body = Rect.fromLTWH(0, 0, size.width, size.height - tail);
    final r = body.height / 2;
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(body, Radius.circular(r)))
      ..moveTo(size.width / 2 - 7, body.bottom - 1)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width / 2 + 7, body.bottom - 1)
      ..close();
    canvas.drawShadow(path, Colors.black, 3, false);
    canvas.drawPath(path, Paint()..color = fill);
    canvas.drawPath(
      path,
      Paint()
        ..color = border
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(_BubblePainter old) => old.fill != fill || old.border != border;
}
