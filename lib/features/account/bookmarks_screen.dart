import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/error/failure.dart';
import '../../data/api/api_client.dart';
import '../../data/stations/station.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/account_bookmarks.dart';
import '../../state/city.dart';
import '../../state/stations.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/availability.dart';
import '../../ui/widgets/chips.dart';
import '../../ui/widgets/failure_view.dart';
import '../../ui/widgets/layout.dart';
import 'widgets.dart';

/// The favourite stations, with their live counts, each removable.
class BookmarksScreen extends ConsumerWidget {
  const BookmarksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final contract = ref.watch(currentContractProvider);
    final brand = brandOr(l, contract?.displayName);
    return AccountPage(
      title: l.accountBookmarksTitle,
      children: [
        AccountGate(
          brand: brand,
          builder: (_) {
            final bookmarks = ref.watch(stationBookmarksProvider);
            final list = bookmarks.value;
            if (list == null) {
              if (bookmarks.hasError) {
                return FailureView(
                  failure: AppFailure.from(bookmarks.error!),
                  brand: brand,
                  onRetry: () => ref.invalidate(stationBookmarksProvider),
                );
              }
              return const Padding(
                padding: EdgeInsets.all(Space.xxxl),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            if (list.isEmpty) {
              return EmptyState(
                icon: LucideIcons.heart,
                title: l.accountBookmarksEmptyTitle,
                body: l.accountBookmarksEmptyBody,
              );
            }
            final stations = contract == null
                ? const <Station>[]
                : ref.watch(stationsProvider(contract.name)).stations;
            return Column(
              children: [
                for (final n in list) ...[
                  _BookmarkCard(
                    number: n,
                    station: stations.firstWhereOrNull((s) => s.number == n),
                    brand: brand,
                  ),
                  const SizedBox(height: Space.m),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

class _BookmarkCard extends ConsumerWidget {
  const _BookmarkCard({required this.number, required this.station, required this.brand});

  final int number;
  final Station? station;
  final String brand;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final s = station;
    final name = s?.name ?? l.accountBookmarkStation(number);
    Future<void> remove() async {
      final messenger = ScaffoldMessenger.of(context);
      final r = await ref.read(stationBookmarksProvider.notifier).toggle(number);
      if (!context.mounted) return;
      switch (r) {
        case WriteOk():
          messenger.showSnackBar(SnackBar(content: Text(l.accountBookmarkRemoved(name))));
        case WriteFailed(:final failure):
          showFailureSnack(context, failure, brand: brand);
        case null:
          break;
      }
    }

    return AppCard(
      key: Key('bookmarks.$number'),
      onTap: s == null ? null : () => context.go('/map?station=$number'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: TextStyles.rowTitle),
                    Text(
                      s == null || s.address.isEmpty
                          ? l.stationNumber(number)
                          : l.stationNumberAddress(number, s.address),
                      style: TextStyles.secondary,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Semantics(
                container: true,
                button: true,
                label: l.accountBookmarkRemoveNamed(name),
                excludeSemantics: true,
                child: RoundIconButton(
                  icon: LucideIcons.heartOff,
                  tooltip: l.accountBookmarkRemove,
                  onTap: remove,
                ),
              ),
            ],
          ),
          if (s != null) ...[
            const SizedBox(height: Space.m),
            if (s.canRent || s.canReturn)
              AvailabilityFigures(
                mechanical: s.main.mechanical,
                electrical: s.main.electrical,
                docks: s.main.stands,
                compact: true,
                dim: !s.connected,
              )
            else
              StateChip(l.stationClosed, tone: ChipTone.danger),
          ],
        ],
      ),
    );
  }
}
