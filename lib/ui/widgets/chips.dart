import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'layout.dart';

enum ChipTone { success, warning, danger, neutral, brick, info }

/// Small state pill of the design system (Payé, À régler, Batterie faible,
/// Inclus, Conseillé).
class StateChip extends StatelessWidget {
  const StateChip(this.label, {super.key, this.tone = ChipTone.neutral, this.icon});

  final String label;
  final ChipTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = switch (tone) {
      ChipTone.success => (Palette.success, Palette.chipSuccess),
      ChipTone.warning => (Palette.electric, Palette.chipWarning),
      ChipTone.danger => (Palette.danger, Palette.chipDanger),
      ChipTone.neutral => (Palette.text2, Palette.relief),
      ChipTone.brick => (Palette.brickLight, Palette.chipBrick),
      ChipTone.info => (Palette.docks, Palette.chipInfo),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(Radii.chip)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 14, color: fg), const SizedBox(width: 4)],
          Text(
            label,
            style: TextStyle(
              fontFamily: Fonts.body,
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

/// A selectable filter pill (Vélos, Électriques, Places, Terminal CB).
class FilterPill extends StatelessWidget {
  const FilterPill({
    super.key,
    required this.label,
    required this.icon,
    required this.iconColor,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color iconColor;
  final bool selected;
  final VoidCallback onTap;

  /// Drawn height; the touch area reaches [Space.touch].
  static const _drawn = 40.0;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      // The strips above and below the drawn pill answer too.
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: (Space.touch - _drawn) / 2),
          child: _pill(),
        ),
      ),
    );
  }

  Widget _pill() {
    return Material(
      color: selected ? Palette.text : Palette.card.withValues(alpha: 0.92),
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: _drawn),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 18, color: selected ? Palette.background : iconColor),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: Fonts.body,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: selected ? Palette.background : Palette.text,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Rounded card of the design system.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(Space.l),
    this.onTap,
    this.color,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color ?? Palette.card,
      borderRadius: BorderRadius.circular(Radii.card),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Upper-case section label (ÉTIQUETTE).
class SectionLabel extends StatelessWidget {
  const SectionLabel(
    this.text, {
    super.key,
    this.padding = const EdgeInsets.fromLTRB(Space.page, Space.xl, Space.page, Space.s),
  });

  final String text;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Padding(
    padding: padding,
    child: Text(text.toUpperCase(), style: TextStyles.label),
  );
}

/// Round icon button floating over the map: 52 pt, 48 on a short screen
/// ([isCompactScreen]), above [Space.touch] either way.
class MapFab extends StatelessWidget {
  const MapFab({
    super.key,
    required this.icon,
    required this.onTap,
    required this.tooltip,
    this.busy = false,
    this.badge,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String tooltip;
  final bool busy;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final side = isCompactScreen(context) ? 48.0 : 52.0;
    return Tooltip(
      message: tooltip,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            color: Palette.card.withValues(alpha: 0.95),
            shape: const CircleBorder(),
            elevation: 2,
            shadowColor: Colors.black54,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onTap,
              child: SizedBox(
                width: side,
                height: side,
                child: Center(
                  child: busy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(icon, size: 22, color: Palette.text),
                ),
              ),
            ),
          ),
          if (badge != null)
            Positioned(
              right: -4,
              top: -6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: Palette.brick,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  badge!,
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Palette.ink),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
