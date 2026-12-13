import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// Title row of a full screen: a round close or back button, then the
/// screen title in Bricolage (mockup "Libérer un vélo", "Compte").
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({
    super.key,
    required this.title,
    this.onLeading,
    this.leadingIcon = LucideIcons.x,
    this.leadingTooltip,
    this.actions = const [],
    this.padding = const EdgeInsets.fromLTRB(Space.page, Space.l, Space.page, Space.l),
  });

  final String title;

  /// Null hides the round button (root screens of a tab).
  final VoidCallback? onLeading;
  final IconData leadingIcon;
  final String? leadingTooltip;
  final List<Widget> actions;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        children: [
          if (onLeading != null) ...[
            RoundIconButton(icon: leadingIcon, onTap: onLeading!, tooltip: leadingTooltip),
            const SizedBox(width: Space.l),
          ],
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: TextStyles.screenTitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          ...actions,
        ],
      ),
    );
  }
}

/// The round 44 pt button of the mockup's headers.
class RoundIconButton extends StatelessWidget {
  const RoundIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.color,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final button = Material(
      color: color ?? Palette.field,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox.square(
          dimension: Space.touch,
          child: Icon(icon, size: 20, color: Palette.text),
        ),
      ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip, child: button);
  }
}

/// A card of rows separated by hairlines (mockup: conditions of a ride,
/// account menus).
class InfoList extends StatelessWidget {
  const InfoList({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Palette.card,
      borderRadius: BorderRadius.circular(Radii.card),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(height: 1, thickness: 1, color: Palette.field),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// One row of an [InfoList]: an icon, a text, optionally a trailing widget
/// and a tap action (then a chevron is shown unless [trailing] is given).
class InfoRow extends StatelessWidget {
  const InfoRow({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.iconColor,
    this.trailing,
    this.onTap,
    this.danger = false,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Color? iconColor;
  final Widget? trailing;
  final VoidCallback? onTap;

  /// Destructive action (sign out, delete): red title.
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final trailingWidget =
        trailing ??
        (onTap != null ? Icon(LucideIcons.chevronRight, size: 18, color: Palette.muted) : null);
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.l, vertical: Space.m),
          child: Row(
            children: [
              Icon(icon, size: 20, color: iconColor ?? (danger ? Palette.danger : Palette.text2)),
              const SizedBox(width: Space.l),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: TextStyles.body.copyWith(
                        color: danger ? Palette.danger : Palette.text,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(subtitle!, style: TextStyles.secondary),
                    ],
                  ],
                ),
              ),
              if (trailingWidget != null) ...[const SizedBox(width: Space.m), trailingWidget],
            ],
          ),
        ),
      ),
    );
  }
}

/// A tinted banner with an icon, a title, a subtitle and a trailing figure
/// (mockup: "Vélo réservé pour vous ... 12:41").
class TintedBanner extends StatelessWidget {
  const TintedBanner({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.color,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;

  /// [Palette.brick] by default.
  final Color? color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = this.color ?? Palette.brick;
    return Material(
      color: Color.alphaBlend(color.withValues(alpha: 0.12), Palette.card),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.card),
        side: BorderSide(color: color.withValues(alpha: 0.35)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(Space.l),
          child: Row(
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(width: Space.l),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: TextStyles.bodyStrong),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(subtitle!, style: TextStyles.secondary),
                    ],
                  ],
                ),
              ),
              if (trailing != null) ...[const SizedBox(width: Space.m), trailing!],
            ],
          ),
        ),
      ),
    );
  }
}

/// An empty or blocked state: icon, title, explanation, optional action.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, this.body, this.action});

  final IconData icon;
  final String title;
  final String? body;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.page, vertical: Space.xxxl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(color: Palette.field, shape: BoxShape.circle),
            child: Icon(icon, size: 28, color: Palette.text2),
          ),
          const SizedBox(height: Space.l),
          Text(title, style: TextStyles.section, textAlign: TextAlign.center),
          if (body != null) ...[
            const SizedBox(height: Space.s),
            Text(
              body!,
              style: TextStyles.body.copyWith(color: Palette.text2),
              textAlign: TextAlign.center,
            ),
          ],
          if (action != null) ...[const SizedBox(height: Space.xl), action!],
        ],
      ),
    );
  }
}

/// A big figure with a caption under it (mockup: "11 mécaniques",
/// statistics).
class Figure extends StatelessWidget {
  const Figure({super.key, required this.value, required this.caption, this.color, this.icon});

  final String value;
  final String caption;

  /// [Palette.text] by default.
  final Color? color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(value, style: TextStyles.figure.copyWith(color: color)),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 14, color: Palette.text2),
              const SizedBox(width: Space.xs),
            ],
            Flexible(child: Text(caption, style: TextStyles.secondary)),
          ],
        ),
      ],
    );
  }
}
