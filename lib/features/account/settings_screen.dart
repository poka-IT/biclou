import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/error/failure.dart';
import '../../core/log/log.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/city.dart';
import '../../state/environment.dart';
import '../../state/screen_wake.dart';
import '../../state/session.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/failure_view.dart';
import '../../ui/widgets/layout.dart';
import '../login/sign_out.dart';
import 'links.dart';
import 'widgets.dart';

/// Preferences (mockup 12, "Application" and the account actions): city,
/// connected devices, diagnostics, sign out.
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final contract = ref.watch(currentContractProvider);
    final brand = brandOr(l, contract?.displayName);
    final session = ref.watch(sessionControllerProvider);
    final otherCities = ref.watch(citySessionsProvider).others(ref.watch(cityChoiceProvider));
    final env = ref.watch(appEnvironmentProvider);
    final screenOn = ref.watch(rideScreenOnChoiceProvider);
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
                trailing: const Icon(LucideIcons.externalLink, size: 18, color: Palette.text2),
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
