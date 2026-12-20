import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../state/app_update.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/layout.dart';
import 'update_sheet.dart';

/// Non-blocking banner on the map when a newer release is available on the
/// active update channel (GitHub APK, Google Play or App Store). Dismissing it
/// hides the banner for that version while keeping the update reachable from
/// Préférences.
class UpdateBanner extends ConsumerWidget {
  const UpdateBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appUpdateControllerProvider);
    final version = state.availableVersion;
    if (!state.showBanner || version == null) return const SizedBox.shrink();
    final l = L10n.of(context);
    void dismiss() => unawaited(ref.read(appUpdateControllerProvider.notifier).dismissBanner());

    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.l, Space.s, Space.l, 0),
      child: Dismissible(
        key: ValueKey('update.banner.$version'),
        onDismissed: (_) => dismiss(),
        child: TintedBanner(
          key: const Key('update.banner'),
          icon: LucideIcons.download,
          color: Palette.brick,
          title: l.updateBannerTitle(version),
          subtitle: l.updateBannerBody,
          trailing: IconButton(
            key: const Key('update.banner.dismiss'),
            onPressed: dismiss,
            tooltip: l.updateBannerDismiss,
            constraints: const BoxConstraints.tightFor(width: Space.touch, height: Space.touch),
            padding: EdgeInsets.zero,
            icon: Icon(LucideIcons.x, size: 20, color: Palette.text2),
          ),
          onTap: () => showUpdateSheet(context),
        ),
      ),
    );
  }
}
