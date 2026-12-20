import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_updater.dart';
import '../../core/format.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/app_update.dart';
import '../../state/environment.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/failure_view.dart';
import '../account/links.dart';

/// Opens the modal bottom sheet detailing the available GitHub APK update,
/// with changelog, download progress, permission guidance and install action.
Future<void> showUpdateSheet(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => const _UpdateSheet(),
);

class _UpdateSheet extends ConsumerWidget {
  const _UpdateSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final state = ref.watch(appUpdateControllerProvider);
    final currentVersion = ref.watch(appEnvironmentProvider.select((e) => e.appVersion));
    final release = state.release;
    final storeUpdate = state.storeUpdate;
    final version = state.availableVersion;
    final ctrl = ref.read(appUpdateControllerProvider.notifier);

    if (version == null) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Space.page, 0, Space.page, Space.xl),
          child: Text(l.updateUpToDateSnack(currentVersion), style: TextStyles.body),
        ),
      );
    }

    final subtitle = release != null && release.apkSize > 0
        ? l.updateSheetVersionsSize(currentVersion, version, Fmt.fileSize(release.apkSize))
        : l.updateSheetVersions(currentVersion, version);
    final lines = _changelogLines(state.availableNotes);
    final failure = state.failure;
    final storeLabel = switch (state.channel) {
      UpdateChannel.googlePlay => l.updateStoreGooglePlay,
      UpdateChannel.appStore => l.updateStoreAppStore,
      _ => null,
    };
    final brand = switch (state.channel) {
      UpdateChannel.googlePlay => 'Google Play',
      UpdateChannel.appStore => 'App Store',
      _ => 'GitHub',
    };

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.8),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(Space.page, 0, Space.page, Space.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Palette.chipBrick,
                      borderRadius: BorderRadius.circular(Radii.tile),
                    ),
                    child: Icon(LucideIcons.download, size: 22, color: Palette.brickLight),
                  ),
                  const SizedBox(width: Space.m),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l.updateSheetTitle, style: TextStyles.section),
                        const SizedBox(height: 2),
                        Text(subtitle, style: TextStyles.secondary),
                      ],
                    ),
                  ),
                ],
              ),
              if (lines.isNotEmpty) ...[
                const SizedBox(height: Space.l),
                Text(l.updateChangelogTitle.toUpperCase(), style: TextStyles.label),
                const SizedBox(height: Space.s),
                Container(
                  padding: const EdgeInsets.all(Space.l),
                  decoration: BoxDecoration(
                    color: Palette.card,
                    borderRadius: BorderRadius.circular(Radii.card),
                    border: Border.all(color: Palette.field),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var i = 0; i < lines.length; i++) ...[
                        if (i > 0) const SizedBox(height: Space.s),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('•', style: TextStyles.body.copyWith(color: Palette.brickLight)),
                            const SizedBox(width: Space.s),
                            Expanded(child: Text(lines[i], style: TextStyles.body)),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
              if (failure != null) ...[
                const SizedBox(height: Space.l),
                FailureBanner(failure: failure, brand: brand),
              ],
              if (state.phase == UpdatePhase.downloading) ...[
                const SizedBox(height: Space.l),
                ClipRRect(
                  borderRadius: BorderRadius.circular(Radii.chip),
                  child: LinearProgressIndicator(
                    value: state.progress,
                    minHeight: 8,
                    backgroundColor: Palette.field,
                    color: Palette.brick,
                  ),
                ),
                const SizedBox(height: Space.s),
                Text(
                  state.totalBytes > 0
                      ? l.updateDownloadingProgress(
                          Fmt.fileSize(state.receivedBytes),
                          Fmt.fileSize(state.totalBytes),
                        )
                      : l.updateDownloading,
                  style: TextStyles.secondary,
                ),
              ],
              if (state.phase == UpdatePhase.verifying) ...[
                const SizedBox(height: Space.l),
                Row(
                  children: [
                    const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    const SizedBox(width: Space.m),
                    Text(l.updateVerifying, style: TextStyles.secondary),
                  ],
                ),
              ],
              if (state.phase == UpdatePhase.needsPermission) ...[
                const SizedBox(height: Space.l),
                Container(
                  padding: const EdgeInsets.all(Space.m),
                  decoration: BoxDecoration(
                    color: Palette.chipWarning,
                    borderRadius: BorderRadius.circular(Radii.tile),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(LucideIcons.shieldAlert, size: 20, color: Palette.electric),
                      const SizedBox(width: Space.m),
                      Expanded(child: Text(l.updatePermissionNeeded, style: TextStyles.body)),
                    ],
                  ),
                ),
              ],
              if (state.phase == UpdatePhase.readyToInstall) ...[
                const SizedBox(height: Space.m),
                Text(l.updateReadyHint, style: TextStyles.secondary),
              ],
              const SizedBox(height: Space.l),
              if (storeUpdate != null && storeLabel != null) ...[
                FilledButton.icon(
                  key: const Key('update.openStore'),
                  onPressed: () => openExternal(context, storeUpdate.storeUrl),
                  icon: const Icon(LucideIcons.externalLink, size: 18),
                  label: Text(l.updateOpenStore(storeLabel)),
                ),
                const SizedBox(height: Space.s),
                TextButton(
                  key: const Key('update.later'),
                  onPressed: () {
                    unawaited(ctrl.dismissBanner());
                    Navigator.pop(context);
                  },
                  child: Text(l.updateLater),
                ),
              ] else if (release != null) ...[
                switch (state.phase) {
                  UpdatePhase.downloading => OutlinedButton(
                    key: const Key('update.cancel'),
                    onPressed: ctrl.cancelDownload,
                    child: Text(l.cancel),
                  ),
                  UpdatePhase.verifying => const SizedBox.shrink(),
                  UpdatePhase.needsPermission => FilledButton(
                    key: const Key('update.permission'),
                    onPressed: () => unawaited(ctrl.openPermissionSettings()),
                    child: Text(l.updateOpenPermissionSettings),
                  ),
                  UpdatePhase.readyToInstall => FilledButton(
                    key: const Key('update.install'),
                    onPressed: () => unawaited(ctrl.downloadAndInstall()),
                    child: Text(l.updateInstallNow),
                  ),
                  _ => FilledButton(
                    key: const Key('update.download'),
                    onPressed: () => unawaited(ctrl.downloadAndInstall()),
                    child: Text(l.updateDownloadInstall),
                  ),
                },
                const SizedBox(height: Space.s),
                Row(
                  children: [
                    Expanded(
                      child: TextButton.icon(
                        key: const Key('update.github'),
                        onPressed: () => openExternal(context, release.htmlUrl),
                        icon: const Icon(LucideIcons.externalLink, size: 16),
                        label: Text(l.updateOpenGitHub),
                      ),
                    ),
                    if (state.phase != UpdatePhase.downloading &&
                        state.phase != UpdatePhase.verifying)
                      Expanded(
                        child: TextButton(
                          key: const Key('update.later'),
                          onPressed: () {
                            unawaited(ctrl.dismissBanner());
                            Navigator.pop(context);
                          },
                          child: Text(l.updateLater),
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

List<String> _changelogLines(String notes) {
  final out = <String>[];
  for (final raw in notes.split('\n')) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) continue;
    final stripped =
        trimmed.startsWith('- ') || trimmed.startsWith('* ') || trimmed.startsWith('• ')
        ? trimmed.substring(2).trim()
        : trimmed;
    if (stripped.isNotEmpty) out.add(stripped);
  }
  return out;
}
