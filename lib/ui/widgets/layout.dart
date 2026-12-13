import 'package:flutter/rendering.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// Screens shorter than this, in points at the user's text size, take the
/// compact layout: 16:9 phones (360 × 640, reported 2026-12-13), 18:9 ones
/// of 720 to 740, the iPhone SE (667), and taller phones with a large text
/// setting. The map keeps more room there: one-line search bar, tighter
/// bars, a lower tab bar; every control keeps [Space.touch].
const compactScreenHeight = 760.0;

bool isCompactScreen(BuildContext context) {
  final height = MediaQuery.sizeOf(context).height;
  final textScale = MediaQuery.textScalerOf(context).scale(100) / 100;
  return height / textScale < compactScreenHeight;
}

/// The first of [texts] that fits on one line in the width given, measured
/// at the user's text size. When none fits: nothing if [orNothing], else
/// the last one cut. A label takes its short form rather than lose its end
/// ("Libérer" for "Libérer un vélo" on a 360 pt phone); a hint that would
/// wrap goes.
class FirstFitText extends StatelessWidget {
  const FirstFitText(this.texts, {super.key, this.style, this.orNothing = false})
    : assert(texts.length > 0);

  final List<String> texts;
  final TextStyle? style;
  final bool orNothing;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final base = DefaultTextStyle.of(context).style.merge(style);
      final scaler = MediaQuery.textScalerOf(context);
      final direction = Directionality.of(context);
      for (final t in texts) {
        final painter = TextPainter(
          text: TextSpan(text: t, style: base),
          textDirection: direction,
          textScaler: scaler,
          maxLines: 1,
        )..layout(maxWidth: box.maxWidth);
        final fits = !painter.didExceedMaxLines;
        painter.dispose();
        if (fits) return Text(t, style: style, maxLines: 1, semanticsLabel: texts.first);
      }
      if (orNothing) return const SizedBox.shrink();
      return Text(
        texts.last,
        style: style,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        semanticsLabel: texts.first,
      );
    },
  );
}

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

/// A secondary action beside a main button: an icon over a short label, as
/// tall as the main button and without fill, so that the main button keeps
/// the eye. Muted when [onTap] is null.
class StackedAction extends StatelessWidget {
  const StackedAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
    this.semanticsLabel,
  });

  final Widget icon;
  final Widget label;
  final VoidCallback? onTap;

  /// Icon and label; [Palette.text] by default.
  final Color? color;

  /// Read out instead of the label, when the label is cut short.
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final tint = onTap == null ? Palette.muted : color ?? Palette.text;
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: semanticsLabel,
      excludeSemantics: semanticsLabel != null,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Radii.tile),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 64, minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.s, vertical: Space.xs),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconTheme.merge(
                  data: IconThemeData(size: 22, color: tint),
                  child: icon,
                ),
                const SizedBox(height: 2),
                DefaultTextStyle.merge(
                  style: TextStyles.secondary.copyWith(color: tint, fontWeight: FontWeight.w600),
                  maxLines: 1,
                  child: label,
                ),
              ],
            ),
          ),
        ),
      ),
    );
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

/// Tells [onHeight] the height [child] takes, after the first layout and
/// after each layout that changes it, once the frame is drawn (the listener
/// may rebuild).
class MeasureHeight extends SingleChildRenderObjectWidget {
  const MeasureHeight({super.key, required this.onHeight, super.child});

  final ValueChanged<double> onHeight;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderMeasureHeight(onHeight);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderMeasureHeight).onHeight = onHeight;
}

class _RenderMeasureHeight extends RenderProxyBox {
  _RenderMeasureHeight(this.onHeight);

  ValueChanged<double> onHeight;
  double? _reported;

  @override
  void performLayout() {
    super.performLayout();
    final height = size.height;
    if (height == _reported) return;
    _reported = height;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (attached) onHeight(height);
    });
  }
}
