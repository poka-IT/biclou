import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../theme/tokens.dart';

/// The three figures of a station: mechanical bikes, electric bikes, free
/// docks, each with its colour and icon (colour is never the only cue).
class AvailabilityFigures extends StatelessWidget {
  const AvailabilityFigures({
    super.key,
    required this.mechanical,
    required this.electrical,
    required this.docks,
    this.compact = false,
    this.dim = false,
  });

  final int mechanical;
  final int electrical;
  final int docks;
  final bool compact;

  /// Figures may be stale (station offline): shown muted.
  final bool dim;

  @override
  Widget build(BuildContext context) {
    final style = compact ? TextStyles.figureSmall : TextStyles.figure;
    Widget figure(int value, Color color, IconData icon, String label) => Expanded(
      child: Semantics(
        label: '$value $label',
        excludeSemantics: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$value',
              style: style.copyWith(color: dim ? color.withValues(alpha: 0.55) : color),
            ),
            const SizedBox(height: Space.xs),
            Row(
              children: [
                Icon(icon, size: compact ? 14 : 16, color: Palette.text2),
                const SizedBox(width: Space.xs),
                Flexible(
                  child: Text(
                    label,
                    style: compact
                        ? TextStyles.secondary
                        : TextStyles.body.copyWith(color: Palette.text2),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );

    return Row(
      children: [
        figure(
          mechanical,
          Palette.mechanical,
          LucideIcons.bike,
          mechanical > 1 ? 'mécaniques' : 'mécanique',
        ),
        figure(
          electrical,
          Palette.electric,
          LucideIcons.zap,
          electrical > 1 ? 'électriques' : 'électrique',
        ),
        figure(docks, Palette.docks, LucideIcons.squareParking, docks > 1 ? 'places' : 'place'),
      ],
    );
  }
}

/// The three figures of a station on one line, for the map's sheet: each a
/// coloured number between its icon and its word, spread over the width.
/// A narrow screen scales the line down rather than cutting a word.
class AvailabilityLine extends StatelessWidget {
  const AvailabilityLine({
    super.key,
    required this.mechanical,
    required this.electrical,
    required this.docks,
    this.dim = false,
  });

  final int mechanical;
  final int electrical;
  final int docks;

  /// Figures may be stale (station offline): shown muted.
  final bool dim;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    Widget figure(int value, Color color, IconData icon, String label) {
      final tint = dim ? color.withValues(alpha: 0.55) : color;
      return Semantics(
        label: '$value $label',
        excludeSemantics: true,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 17, color: tint),
            const SizedBox(width: 6),
            Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text('$value', style: TextStyles.figureSmall.copyWith(color: tint)),
                const SizedBox(width: Space.xs),
                Text(label, style: TextStyles.secondary),
              ],
            ),
          ],
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, box) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: box.maxWidth),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              figure(
                mechanical,
                Palette.mechanical,
                LucideIcons.bike,
                l.planMechanicalCaption(mechanical),
              ),
              const SizedBox(width: Space.m),
              figure(
                electrical,
                Palette.electric,
                LucideIcons.zap,
                l.planElectricCaption(electrical),
              ),
              const SizedBox(width: Space.m),
              figure(docks, Palette.docks, LucideIcons.squareParking, l.planDocksCaption(docks)),
            ],
          ),
        ),
      ),
    );
  }
}

/// The capacity bar: mechanical, electric and free docks in proportion.
class CapacityBar extends StatelessWidget {
  const CapacityBar({
    super.key,
    required this.mechanical,
    required this.electrical,
    required this.docks,
    this.height = 8,
  });

  final int mechanical;
  final int electrical;
  final int docks;
  final double height;

  @override
  Widget build(BuildContext context) {
    final total = mechanical + electrical + docks;
    if (total == 0) {
      return Container(
        height: height,
        decoration: BoxDecoration(
          color: Palette.relief,
          borderRadius: BorderRadius.circular(height),
        ),
      );
    }
    Widget part(int n, Color c) => n == 0
        ? const SizedBox.shrink()
        : Expanded(
            flex: n,
            child: Container(
              height: height,
              margin: const EdgeInsets.symmetric(horizontal: 1.5),
              decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(height)),
            ),
          );
    return ExcludeSemantics(
      child: Row(
        children: [
          part(mechanical, Palette.mechanical),
          part(electrical, Palette.electric),
          part(docks, Palette.docks.withValues(alpha: 0.75)),
        ],
      ),
    );
  }
}
