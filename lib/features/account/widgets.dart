import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../state/session.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/layout.dart';
import '../../ui/widgets/sign_in_required.dart';

/// `2 juillet 2027`.
String longDate(DateTime d) => DateFormat('d MMMM y', 'fr').format(d.toLocal());

/// `juillet 2025`.
String monthYear(DateTime d) => DateFormat('MMMM y', 'fr').format(d.toLocal());

/// A sub-screen of the account tab: a back button and a title, then
/// [children] in a scrolling list with the page margins.
class AccountPage extends StatelessWidget {
  const AccountPage({
    super.key,
    required this.title,
    required this.children,
    this.actions = const [],
  });

  final String title;
  final List<Widget> children;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(Space.page, Space.l, Space.page, Space.xxxl),
          children: [
            ScreenHeader(
              title: title,
              padding: const EdgeInsets.only(bottom: Space.l),
              onLeading: context.canPop() ? context.pop : null,
              leadingIcon: LucideIcons.chevronLeft,
              leadingTooltip: MaterialLocalizations.of(context).backButtonTooltip,
              actions: actions,
            ),
            ...children,
          ],
        ),
      ),
    );
  }
}

/// Builds [builder] for a signed-in session; a sign-in prompt when signed
/// out; a spinner while the stored session is read.
class AccountGate extends ConsumerWidget {
  const AccountGate({super.key, required this.brand, required this.builder});

  final String brand;
  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      switch (ref.watch(sessionControllerProvider)) {
        SessionUnknown() => const Padding(
          padding: EdgeInsets.all(Space.xxxl),
          child: Center(child: CircularProgressIndicator()),
        ),
        SignedOut() => SignInRequired(brand: brand),
        SignedIn() => builder(context),
      };
}

/// A menu row of the mockup: the icon in a rounded tile, a title, an
/// optional value and a chevron.
class MenuRow extends StatelessWidget {
  const MenuRow({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.value,
    this.trailing,
    this.onTap,
    this.danger = false,
  });

  final IconData icon;
  final String title;
  final String? subtitle;

  /// Short text right of the title (`2`, `CB •••• 7061`).
  final String? value;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final color = danger ? Palette.danger : Palette.text;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.l, vertical: Space.s),
          child: Row(
            children: [
              IconTile(icon: icon, color: danger ? Palette.danger : Palette.text),
              const SizedBox(width: Space.l),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(title, style: TextStyles.body.copyWith(fontSize: 16, color: color)),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(subtitle!, style: TextStyles.secondary),
                    ],
                  ],
                ),
              ),
              if (value != null) ...[
                const SizedBox(width: Space.s),
                Text(value!, style: TextStyles.body.copyWith(color: Palette.text2)),
              ],
              if (trailing != null) ...[const SizedBox(width: Space.s), trailing!],
              if (trailing == null && onTap != null) ...[
                const SizedBox(width: Space.s),
                Icon(LucideIcons.chevronRight, size: 20, color: Palette.text2),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// The rounded square holding a row's icon or a small figure (`+10`).
class IconTile extends StatelessWidget {
  const IconTile({super.key, this.icon, this.text, this.color, this.background});

  final IconData? icon;
  final String? text;

  /// [Palette.text] by default.
  final Color? color;

  /// [Palette.field] by default.
  final Color? background;

  @override
  Widget build(BuildContext context) => Container(
    width: 40,
    height: 40,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: background ?? Palette.field,
      borderRadius: BorderRadius.circular(Radii.tile),
    ),
    child: icon != null
        ? Icon(icon, size: 20, color: color ?? Palette.text)
        : Text(text ?? '', style: TextStyles.bodyStrong.copyWith(color: color ?? Palette.text)),
  );
}

/// A small pill with a figure (`10 pts`, `4,00 €`).
class ValuePill extends StatelessWidget {
  const ValuePill(this.text, {super.key, this.color});

  final String text;

  /// [Palette.text2] by default.
  final Color? color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: Palette.relief,
      borderRadius: BorderRadius.circular(Radii.chip),
    ),
    child: Text(
      text,
      style: TextStyles.secondary.copyWith(color: color, fontWeight: FontWeight.w600),
    ),
  );
}

/// A label and its value, stacked (mockup "Réglages": Nom, E-mail...).
class FieldRow extends StatelessWidget {
  const FieldRow({
    super.key,
    required this.label,
    required this.value,
    this.badge,
    this.onTap,
    this.muted = false,
  });

  final String label;
  final String value;
  final Widget? badge;
  final VoidCallback? onTap;

  /// The value is a placeholder ("Non renseigné").
  final bool muted;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 64),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Space.l, vertical: Space.m),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: TextStyles.secondary),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: TextStyles.body.copyWith(
                      fontSize: 16,
                      color: muted ? Palette.text2 : Palette.text,
                    ),
                  ),
                ],
              ),
            ),
            if (badge != null) ...[const SizedBox(width: Space.s), badge!],
            if (onTap != null) ...[
              const SizedBox(width: Space.s),
              Icon(LucideIcons.chevronRight, size: 20, color: Palette.text2),
            ],
          ],
        ),
      ),
    ),
  );
}

/// Section title of the account screens, with the page's own margins.
class AccountSection extends StatelessWidget {
  const AccountSection(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(Space.xs, Space.xl, Space.xs, Space.s),
    child: Text(text.toUpperCase(), style: TextStyles.label),
  );
}

/// The brand of the current city for sentences, or the app name.
String brandOr(L10n l, String? brand) => brand == null || brand.isEmpty ? l.appName : brand;
