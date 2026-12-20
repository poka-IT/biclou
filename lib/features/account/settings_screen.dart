import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_updater.dart';
import '../../core/error/failure.dart';
import '../../core/log/log.dart';
import '../../domain/planner.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/app_update.dart';
import '../../state/appearance.dart';
import '../../state/bike_preference.dart';
import '../../state/city.dart';
import '../../state/environment.dart';
import '../../state/screen_wake.dart';
import '../../state/session.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/failure_view.dart';
import '../../ui/widgets/layout.dart';
import '../login/sign_out.dart';
import '../update/update_sheet.dart';
import 'links.dart';
import 'widgets.dart';

/// Preferences (mockup 12, "Application" and the account actions): city,
/// preselected bike, screen during a ride, theme, connected devices,
/// diagnostics, sign out, account deletion.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _signOut(BuildContext context, WidgetRef ref, String brand) async {
    final l = L10n.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.settingsSignOutTitle),
        content: Text(l.settingsSignOutBody(brand)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l.cancel)),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l.signOut)),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await signOutAndForget(ref);
    } catch (e, st) {
      final f = AppFailure.from(e, st, 'account.signOut');
      log.failure('account', f);
      if (context.mounted) showFailureSnack(context, f, brand: brand);
      return;
    }
    log.i('account', 'signed out from settings');
    messenger.showSnackBar(SnackBar(content: Text(l.settingsSignedOut)));
    if (context.mounted) context.go('/account');
  }

  /// Système, Clair, Sombre.
  Future<void> _chooseTheme(BuildContext context, WidgetRef ref, ThemeChoice current) {
    final l = L10n.of(context);
    return _chooseOne(
      context,
      title: l.settingsTheme,
      keyPrefix: 'settings.theme',
      values: ThemeChoice.values,
      current: current,
      icon: (c) => switch (c) {
        ThemeChoice.system => LucideIcons.smartphone,
        ThemeChoice.light => LucideIcons.sun,
        ThemeChoice.dark => LucideIcons.moon,
      },
      label: (c) => _themeLabel(l, c),
      hint: (c) => c == ThemeChoice.system ? l.settingsThemeSystemHint : null,
      onPick: ref.read(themeSettingProvider.notifier).set,
    );
  }

  /// Indifférent, Mécanique, Électrique: the kind the unlock screen
  /// preselects.
  Future<void> _chooseBike(BuildContext context, WidgetRef ref, BikeChoice current) {
    final l = L10n.of(context);
    return _chooseOne(
      context,
      title: l.settingsBike,
      note: l.settingsBikeFallback,
      keyPrefix: 'settings.bike',
      values: const [BikeChoice.any, BikeChoice.mechanical, BikeChoice.electric],
      current: current,
      icon: _bikeIcon,
      iconColor: _bikeColor,
      label: (c) => _bikeLabel(l, c),
      hint: (c) => c == BikeChoice.any ? l.settingsBikeAnyHint : null,
      onPick: ref.read(preferredBikeProvider.notifier).set,
    );
  }

  Future<void> _signOutAll(BuildContext context, WidgetRef ref) async {
    final l = L10n.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.settingsSignOutTitle),
        content: Text(l.settingsSignOutAllBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l.cancel)),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l.signOut)),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await signOutEverywhereAndForget(ref);
    } catch (e, st) {
      final f = AppFailure.from(e, st, 'account.signOutAll');
      log.failure('account', f);
      if (context.mounted) showFailureSnack(context, f);
      return;
    }
    log.i('account', 'signed out of every city from settings');
    messenger.showSnackBar(SnackBar(content: Text(l.settingsSignedOutAll)));
    if (context.mounted) context.go('/account');
  }

  Future<void> _checkOrOpenUpdate(
    BuildContext context,
    WidgetRef ref,
    String currentVersion,
  ) async {
    final current = ref.read(appUpdateControllerProvider);
    if (current.hasUpdate) {
      await showUpdateSheet(context);
      return;
    }
    if (current.phase == UpdatePhase.checking) return;
    final messenger = ScaffoldMessenger.of(context);
    final l = L10n.of(context);
    await ref.read(appUpdateControllerProvider.notifier).checkNow();
    if (!context.mounted) return;
    final after = ref.read(appUpdateControllerProvider);
    final brand = switch (after.channel) {
      UpdateChannel.googlePlay => 'Google Play',
      UpdateChannel.appStore => 'App Store',
      _ => 'GitHub',
    };
    if (after.hasUpdate) {
      await showUpdateSheet(context);
    } else if (after.failure != null) {
      showFailureSnack(context, after.failure!, brand: brand);
    } else if (after.phase == UpdatePhase.upToDate) {
      messenger.showSnackBar(SnackBar(content: Text(l.updateUpToDateSnack(currentVersion))));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final contract = ref.watch(currentContractProvider);
    final brand = brandOr(l, contract?.displayName);
    final session = ref.watch(sessionControllerProvider);
    final otherCities = ref.watch(citySessionsProvider).others(ref.watch(cityChoiceProvider));
    final env = ref.watch(appEnvironmentProvider);
    final screenOn = ref.watch(rideScreenOnChoiceProvider);
    final theme = ref.watch(themeSettingProvider);
    final bike = ref.watch(preferredBikeProvider);
    final update = ref.watch(appUpdateControllerProvider);
    return AccountPage(
      title: l.settingsTitle,
      children: [
        AccountSection(l.settingsSectionApp),
        InfoList(
          children: [
            MenuRow(
              icon: LucideIcons.mapPin,
              title: l.settingsCity,
              value: contract?.displayName,
              onTap: () => context.push('/city'),
            ),
            MenuRow(
              key: const Key('settings.bike'),
              icon: LucideIcons.bike,
              title: l.settingsBike,
              subtitle: l.settingsBikeHint,
              value: _bikeLabel(l, bike),
              onTap: () => _chooseBike(context, ref, bike),
            ),
            MergeSemantics(
              child: MenuRow(
                icon: LucideIcons.sun,
                title: l.settingsRideScreenOn,
                subtitle: l.settingsRideScreenOnHint,
                trailing: Switch(
                  key: const Key('settings.rideScreenOn'),
                  value: screenOn,
                  onChanged: ref.read(rideScreenOnChoiceProvider.notifier).set,
                ),
                onTap: () => ref.read(rideScreenOnChoiceProvider.notifier).set(!screenOn),
              ),
            ),
            MenuRow(
              key: const Key('settings.theme'),
              icon: LucideIcons.moon,
              title: l.settingsTheme,
              value: _themeLabel(l, theme),
              onTap: () => _chooseTheme(context, ref, theme),
            ),
            if (update.eligible)
              MenuRow(
                key: const Key('settings.update'),
                icon: LucideIcons.download,
                title: l.updateSettingsTitle,
                subtitle: switch (update.phase) {
                  UpdatePhase.checking => l.updateSettingsChecking,
                  UpdatePhase.upToDate => l.updateSettingsUpToDate(env.appVersion),
                  _ when update.availableVersion != null => l.updateSettingsAvailable(
                    update.availableVersion!,
                  ),
                  _ => switch (update.channel) {
                    UpdateChannel.googlePlay => l.updateSettingsCheckStore(l.updateStoreGooglePlay),
                    UpdateChannel.appStore => l.updateSettingsCheckStore(l.updateStoreAppStore),
                    _ => l.updateSettingsCheck,
                  },
                },
                value: update.availableVersion,
                onTap: () => _checkOrOpenUpdate(context, ref, env.appVersion),
              ),
            MenuRow(
              icon: LucideIcons.activity,
              title: l.helpDiagnostics,
              subtitle: l.helpDiagnosticsHint,
              onTap: () => context.push('/account/diagnostics'),
            ),
          ],
        ),
        if (session is SignedIn) ...[
          AccountSection(l.settingsSectionAccount),
          InfoList(
            children: [
              MenuRow(
                icon: LucideIcons.monitorSmartphone,
                title: l.settingsDevices,
                subtitle: l.settingsDevicesHint,
                trailing: Icon(LucideIcons.externalLink, size: 18, color: Palette.text2),
                onTap: () => openExternal(context, deviceActivityUrl),
              ),
              MenuRow(
                icon: LucideIcons.logOut,
                title: l.signOut,
                // The other cities stay signed in: say which one this is.
                subtitle: otherCities.isEmpty ? null : brand,
                danger: true,
                onTap: () => _signOut(context, ref, brand),
              ),
              MenuRow(
                key: const Key('settings.deleteAccount'),
                icon: LucideIcons.userX,
                title: l.settingsDeleteAccount,
                // Always name the city: only its account goes.
                subtitle: brand,
                danger: true,
                onTap: () => context.push('/account/settings/delete'),
              ),
            ],
          ),
        ],
        if (otherCities.isNotEmpty) ...[
          if (session is SignedIn)
            const SizedBox(height: Space.m)
          else
            AccountSection(l.settingsSectionAccount),
          InfoList(
            children: [
              MenuRow(
                key: const Key('settings.signOutAll'),
                icon: LucideIcons.logOut,
                title: l.settingsSignOutAll,
                danger: true,
                onTap: () => _signOutAll(context, ref),
              ),
            ],
          ),
        ],
        const SizedBox(height: Space.xl),
        Center(
          child: Text(
            l.settingsVersion(env.appVersion, env.buildNumber),
            style: TextStyles.secondary,
          ),
        ),
      ],
    );
  }
}

String _themeLabel(L10n l, ThemeChoice c) => switch (c) {
  ThemeChoice.system => l.settingsThemeSystem,
  ThemeChoice.light => l.settingsThemeLight,
  ThemeChoice.dark => l.settingsThemeDark,
};

String _bikeLabel(L10n l, BikeChoice c) => switch (c) {
  BikeChoice.any => l.settingsBikeAny,
  BikeChoice.mechanical => l.unlockMechanical,
  BikeChoice.electric => l.unlockElectric,
};

IconData _bikeIcon(BikeChoice c) => switch (c) {
  BikeChoice.any => LucideIcons.star,
  BikeChoice.mechanical => LucideIcons.bike,
  BikeChoice.electric => LucideIcons.zap,
};

/// The colours of the bike kinds on the map and in the planner.
Color? _bikeColor(BikeChoice c) => switch (c) {
  BikeChoice.any => null,
  BikeChoice.mechanical => Palette.mechanical,
  BikeChoice.electric => Palette.electric,
};

/// A sheet of exclusive choices: the one tapped applies at once and closes
/// the sheet. [note] explains the choice under the title.
Future<void> _chooseOne<T extends Enum>(
  BuildContext context, {
  required String title,
  String? note,
  required String keyPrefix,
  required List<T> values,
  required T current,
  required IconData Function(T) icon,
  Color? Function(T)? iconColor,
  required String Function(T) label,
  required String? Function(T) hint,
  required void Function(T) onPick,
}) => showModalBottomSheet<void>(
  context: context,
  showDragHandle: true,
  builder: (context) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(Space.page, 0, Space.page, Space.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyles.section),
          if (note != null) ...[
            const SizedBox(height: Space.xs),
            Text(note, style: TextStyles.secondary),
          ],
          const SizedBox(height: Space.m),
          InfoList(
            children: [
              for (final c in values)
                MergeSemantics(
                  child: Semantics(
                    selected: c == current,
                    inMutuallyExclusiveGroup: true,
                    child: InfoRow(
                      key: Key('$keyPrefix.${c.name}'),
                      icon: icon(c),
                      iconColor: iconColor?.call(c),
                      title: label(c),
                      subtitle: hint(c),
                      trailing: c == current
                          ? Icon(LucideIcons.circleCheck, size: 20, color: Palette.brick)
                          : const SizedBox(width: 20),
                      onTap: () {
                        onPick(c);
                        Navigator.pop(context);
                      },
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    ),
  ),
);
