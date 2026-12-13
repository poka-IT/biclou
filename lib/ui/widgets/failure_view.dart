import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/error/failure.dart';
import '../../l10n/generated/app_localizations.dart';
import '../failure_text.dart';
import '../theme/tokens.dart';

IconData failureIcon(AppFailure f) => switch (f.kind) {
  FailureKind.offline || FailureKind.captivePortal => LucideIcons.wifiOff,
  FailureKind.connectionLost => LucideIcons.unplug,
  FailureKind.timeout => LucideIcons.hourglass,
  FailureKind.insecureNetwork => LucideIcons.shieldAlert,
  FailureKind.serviceDown || FailureKind.maintenance => LucideIcons.serverCrash,
  FailureKind.location => LucideIcons.locateFixed,
  FailureKind.sessionExpired => LucideIcons.user,
  _ => LucideIcons.circleAlert,
};

/// Full-area explanation of a failure, with its reference and a retry.
class FailureView extends StatelessWidget {
  const FailureView({super.key, required this.failure, this.onRetry, this.brand, this.action});

  final AppFailure failure;
  final VoidCallback? onRetry;
  final String? brand;

  /// Replaces the retry button (e.g. "Ouvrir les réglages").
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final text = describeFailure(l, failure, brand: brand ?? 'Le service');
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Space.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(color: Palette.field, shape: BoxShape.circle),
              child: Icon(failureIcon(failure), color: Palette.text2, size: 28),
            ),
            const SizedBox(height: Space.l),
            Text(text.title, style: TextStyles.section, textAlign: TextAlign.center),
            const SizedBox(height: Space.s),
            Text(
              text.body,
              style: TextStyles.body.copyWith(color: Palette.text2),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: Space.xl),
            if (action != null)
              action!
            else if (onRetry != null)
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(LucideIcons.rotateCw, size: 18),
                label: Text(l.retry),
              ),
            const SizedBox(height: Space.m),
            FailureRef(failure: failure),
          ],
        ),
      ),
    );
  }
}

/// The failure's reference, copyable: what the user quotes in a report.
class FailureRef extends StatelessWidget {
  const FailureRef({super.key, required this.failure});

  final AppFailure failure;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return GestureDetector(
      onLongPress: () async {
        await Clipboard.setData(ClipboardData(text: failure.ref));
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.copied)));
        }
      },
      child: Text(
        l.errorRef(failure.ref),
        style: TextStyles.secondary.copyWith(color: Palette.muted),
      ),
    );
  }
}

/// Inline, one-card explanation (inside a sheet or a list).
class FailureBanner extends StatelessWidget {
  const FailureBanner({super.key, required this.failure, this.onRetry, this.brand});

  final AppFailure failure;
  final VoidCallback? onRetry;
  final String? brand;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final text = describeFailure(l, failure, brand: brand ?? 'Le service');
    return Container(
      padding: const EdgeInsets.all(Space.l),
      decoration: BoxDecoration(
        color: Palette.field,
        borderRadius: BorderRadius.circular(Radii.tile),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(failureIcon(failure), color: Palette.danger, size: 20),
          const SizedBox(width: Space.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(text.title, style: TextStyles.bodyStrong),
                const SizedBox(height: 2),
                Text(text.body, style: TextStyles.secondary),
                const SizedBox(height: 4),
                FailureRef(failure: failure),
              ],
            ),
          ),
          if (onRetry != null)
            IconButton(
              onPressed: onRetry,
              tooltip: l.retry,
              icon: const Icon(LucideIcons.rotateCw, size: 20),
            ),
        ],
      ),
    );
  }
}

/// Shows a failure in a snack bar.
void showFailureSnack(
  BuildContext context,
  AppFailure failure, {
  String? brand,
  VoidCallback? onRetry,
}) {
  final l = L10n.of(context);
  final text = describeFailure(l, failure, brand: brand ?? 'Le service');
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 6),
        content: Text('${text.title}. ${text.body}'),
        action: onRetry == null ? null : SnackBarAction(label: l.retry, onPressed: onRetry),
      ),
    );
}
