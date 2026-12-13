import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/error/failure.dart';
import '../../core/format.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/city.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/failure_view.dart';
import 'map_state.dart';

/// One line under the filters when the map cannot be trusted as is: the
/// phone is offline, the operator's servers fail, the data is old, the
/// service is in maintenance, or many stations are down. Tapping it opens
/// the details.
class HealthBanner extends ConsumerWidget {
  const HealthBanner({super.key, required this.contract});

  final String contract;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final health = ref.watch(serviceHealthProvider(contract));
    final brand = ref.watch(currentContractProvider)?.displayName ?? contract;
    final time = health.dataAt == null ? '?' : Fmt.when(health.dataAt!);
    final (String? text, Color color, IconData icon) = switch (health.level) {
      HealthLevel.ok => (null, Palette.text2, LucideIcons.info),
      HealthLevel.cached => (l.healthCached, Palette.text2, LucideIcons.hourglass),
      HealthLevel.stale => (l.healthStale(time), Palette.electric, LucideIcons.hourglass),
      HealthLevel.offline => (l.healthOffline(time), Palette.danger, LucideIcons.wifiOff),
      HealthLevel.serviceDown => (
        l.healthServiceDown(brand, time),
        Palette.danger,
        LucideIcons.serverCrash,
      ),
      HealthLevel.maintenance => (
        l.healthMaintenance(brand),
        Palette.electric,
        LucideIcons.triangleAlert,
      ),
      HealthLevel.noService => (l.healthNoService(brand), Palette.danger, LucideIcons.circleX),
      HealthLevel.degraded => (
        switch ((health.offline, health.closed)) {
          (0, final closed) => l.healthDegradedClosed(closed),
          (final offline, 0) => l.healthDegradedOffline(offline),
          (final offline, final closed) => l.healthDegraded(offline, closed),
        },
        Palette.electric,
        LucideIcons.triangleAlert,
      ),
    };
    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      alignment: Alignment.topCenter,
      child: text == null
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: const EdgeInsets.fromLTRB(Space.l, Space.s, Space.l, 0),
              child: Material(
                color: Palette.card.withValues(alpha: 0.96),
                borderRadius: BorderRadius.circular(Radii.tile),
                child: InkWell(
                  borderRadius: BorderRadius.circular(Radii.tile),
                  onTap: () => showHealthDetails(context, contract),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Space.m, vertical: 10),
                    child: Row(
                      children: [
                        Icon(icon, size: 18, color: color),
                        const SizedBox(width: Space.s),
                        Expanded(
                          child: Text(
                            text,
                            style: TextStyles.secondary.copyWith(color: Palette.text),
                          ),
                        ),
                        Icon(LucideIcons.chevronRight, size: 18, color: Palette.text2),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}

Future<void> showHealthDetails(BuildContext context, String contract) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  builder: (context) => _HealthDetails(contract: contract),
);

class _HealthDetails extends ConsumerWidget {
  const _HealthDetails({required this.contract});

  final String contract;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final health = ref.watch(serviceHealthProvider(contract));
    final c = ref.watch(currentContractProvider);
    final failure = health.failure == null ? null : AppFailure.from(health.failure!);
    final ok = health.total - health.offline - health.closed;
    Widget line(IconData icon, Color color, String text) => Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.s),
      child: Row(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: Space.m),
          Expanded(child: Text(text, style: TextStyles.body)),
        ],
      ),
    );
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Space.page, 0, Space.page, Space.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.healthTitle, style: TextStyles.section),
            if (c != null) Text(c.displayName, style: TextStyles.secondary),
            const SizedBox(height: Space.l),
            if (failure != null) ...[
              FailureBanner(failure: failure, brand: c?.displayName),
              const SizedBox(height: Space.m),
            ],
            if (c?.inMaintenance ?? false)
              line(
                LucideIcons.triangleAlert,
                Palette.electric,
                l.healthMaintenance(c!.displayName),
              ),
            line(LucideIcons.circleCheck, Palette.success, l.healthStationsOk(ok)),
            line(
              LucideIcons.wifiOff,
              health.offline > 0 ? Palette.danger : Palette.text2,
              l.healthStationsOffline(health.offline),
            ),
            line(
              LucideIcons.circleX,
              health.closed > 0 ? Palette.electric : Palette.text2,
              l.healthStationsClosed(health.closed),
            ),
            if (health.dataAt != null)
              line(LucideIcons.clock, Palette.text2, l.healthLastUpdate(Fmt.when(health.dataAt!))),
          ],
        ),
      ),
    );
  }
}
