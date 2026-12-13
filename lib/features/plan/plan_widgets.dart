import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/geo/place.dart';
import '../../domain/planner.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/theme/tokens.dart';

/// The three bike kinds as a segmented control (mockup "Peu importe,
/// Mécanique, Électrique").
class BikeChoiceBar extends StatelessWidget {
  const BikeChoiceBar({
    super.key,
    required this.value,
    required this.onChanged,
    this.compact = false,
  });

  final BikeChoice value;
  final ValueChanged<BikeChoice> onChanged;

  /// Icons alone for the two kinds, to share a row (the label stays for
  /// screen readers).
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    Widget option(BikeChoice choice, String label, IconData? icon, Color iconColor) {
      final selected = value == choice;
      final iconOnly = compact && icon != null;
      return Expanded(
        child: Semantics(
          button: true,
          selected: selected,
          label: iconOnly ? label : null,
          child: Material(
            color: selected ? Palette.relief : Colors.transparent,
            shape: const StadiumBorder(),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: () => onChanged(choice),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: Space.touch),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Space.s),
                  // A narrow segment shrinks its label a little rather than
                  // cutting it ("Mécaniq…" on a 411 dp wide phone).
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (icon != null) Icon(icon, size: iconOnly ? 20 : 18, color: iconColor),
                          if (!iconOnly) ...[
                            if (icon != null) const SizedBox(width: 6),
                            Text(
                              label,
                              maxLines: 1,
                              style: TextStyles.bodyStrong.copyWith(
                                color: selected ? Palette.text : Palette.text2,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Semantics(
      label: l.planBikeChoice,
      container: true,
      child: Container(
        padding: const EdgeInsets.all(Space.xs),
        decoration: BoxDecoration(
          color: Palette.card,
          borderRadius: BorderRadius.circular(Radii.action),
          border: Border.all(color: Palette.field),
        ),
        child: Row(
          children: [
            option(BikeChoice.any, l.planBikeAny, null, Palette.text2),
            option(
              BikeChoice.mechanical,
              l.planBikeMechanical,
              LucideIcons.bike,
              Palette.mechanical,
            ),
            option(BikeChoice.electric, l.planBikeElectric, LucideIcons.zap, Palette.electric),
          ],
        ),
      ),
    );
  }
}

/// How many bikes the group takes, 1 to [maxRiders]: minus, the count,
/// plus. Past one, the count takes the friend colour.
class RidersStepper extends StatelessWidget {
  const RidersStepper({super.key, required this.value, required this.onChanged});

  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final group = value > 1;
    final color = group ? Palette.friend : Palette.text2;
    Widget step(IconData icon, String tooltip, int to, bool enabled) => IconButton(
      onPressed: enabled ? () => onChanged(to) : null,
      tooltip: tooltip,
      icon: Icon(icon, size: 18),
      color: Palette.text,
      disabledColor: Palette.outline,
      constraints: const BoxConstraints.tightFor(width: Space.touch, height: Space.touch),
      padding: EdgeInsets.zero,
    );
    return Semantics(
      container: true,
      label: l.planRidersLabel(value),
      child: Container(
        padding: const EdgeInsets.all(Space.xs),
        decoration: BoxDecoration(
          color: group ? Palette.friendTint : Palette.card,
          borderRadius: BorderRadius.circular(Radii.action),
          border: Border.all(color: group ? Palette.friend : Palette.field),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            step(LucideIcons.minus, l.planRidersLess, value - 1, value > 1),
            ExcludeSemantics(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(group ? LucideIcons.users : LucideIcons.user, size: 16, color: color),
                  const SizedBox(width: 4),
                  Text(
                    '$value',
                    style: TextStyles.figureSmall.copyWith(fontSize: 18, color: color),
                  ),
                ],
              ),
            ),
            step(LucideIcons.plus, l.planRidersMore, value + 1, value < maxRiders),
          ],
        ),
      ),
    );
  }
}

/// The rounded square holding a result's icon (mockup "Résultats").
class IconTile extends StatelessWidget {
  const IconTile({super.key, required this.icon, this.color, this.background});

  final IconData icon;

  /// [Palette.text2] by default.
  final Color? color;

  /// [Palette.field] by default.
  final Color? background;

  @override
  Widget build(BuildContext context) => Container(
    width: 44,
    height: 44,
    decoration: BoxDecoration(
      color: background ?? Palette.field,
      borderRadius: BorderRadius.circular(Radii.tile),
    ),
    child: Icon(icon, size: 20, color: color ?? Palette.text2),
  );
}

IconData placeIcon(PlaceKind kind) => switch (kind) {
  PlaceKind.address => LucideIcons.house,
  PlaceKind.street => LucideIcons.signpost,
  PlaceKind.poi => LucideIcons.mapPin,
  PlaceKind.transit => LucideIcons.trainFront,
  PlaceKind.area => LucideIcons.mapPinned,
  PlaceKind.city => LucideIcons.building2,
  PlaceKind.station => LucideIcons.squareParking,
  PlaceKind.point => LucideIcons.crosshair,
};

/// One row of a result list: icon tile, title, subtitle, trailing.
class ResultRow extends StatelessWidget {
  const ResultRow({
    super.key,
    required this.leading,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  final Widget leading;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.l, vertical: Space.m),
          child: Row(
            children: [
              leading,
              const SizedBox(width: Space.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: TextStyles.rowTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (subtitle != null && subtitle!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: TextStyles.secondary,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null) ...[const SizedBox(width: Space.s), trailing!],
            ],
          ),
        ),
      ),
    );
  }
}

/// Mechanical bikes, electric bikes and docks in one compact line
/// (mockup "Stations favorites": `1 🚲 2 ⚡ 18 P`).
class CompactCounts extends StatelessWidget {
  const CompactCounts({
    super.key,
    required this.mechanical,
    required this.electrical,
    required this.docks,
    this.dim = false,
  });

  final int mechanical;
  final int electrical;
  final int docks;
  final bool dim;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    Widget figure(int n, Color color, IconData icon) => Padding(
      padding: const EdgeInsets.only(left: Space.s),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$n',
            style: TextStyles.figureSmall.copyWith(
              fontSize: 17,
              color: n == 0 || dim ? Palette.muted : color,
            ),
          ),
          const SizedBox(width: 2),
          Icon(icon, size: 14, color: n == 0 || dim ? Palette.muted : color),
        ],
      ),
    );
    return Semantics(
      label: l.planStationCounts(mechanical, electrical, docks),
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          figure(mechanical, Palette.mechanical, LucideIcons.bike),
          figure(electrical, Palette.electric, LucideIcons.zap),
          figure(docks, Palette.docks, LucideIcons.squareParking),
        ],
      ),
    );
  }
}

/// A card of rows separated by hairlines, like [InfoList] but with the
/// result rows' inset.
class ResultGroup extends StatelessWidget {
  const ResultGroup({
    super.key,
    required this.children,
    this.margin = const EdgeInsets.symmetric(horizontal: Space.page),
  });

  final List<Widget> children;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: margin,
      child: Material(
        color: Palette.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.card),
          side: BorderSide(color: Palette.field),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) Divider(height: 1, thickness: 1, color: Palette.field),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}
