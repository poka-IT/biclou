import 'dart:async';

import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/city_activity.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/city.dart';
import '../../state/city_activity.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/layout.dart';
import '../city/switch_city.dart';

/// On the map of a city with nothing going on, what the account of another
/// signed-in city has going on: a ride, an unlock or booking being
/// verified, a booking. A tap shows that city, and its ride screen for a
/// ride. Nothing when every other city is idle.
class ElsewhereBanner extends ConsumerWidget {
  const ElsewhereBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final elsewhere = ref.watch(otherCityActivityProvider);
    if (elsewhere == null) return const SizedBox.shrink();
    final l = L10n.of(context);
    final city =
        ref
            .watch(contractsProvider)
            ?.firstWhereOrNull((c) => c.name == elsewhere.contract)
            ?.cityName ??
        elsewhere.contract;
    final (IconData icon, Color color, String title) = switch (elsewhere.activity) {
      CityActivity.ride => (LucideIcons.bike, Palette.success, l.rideBannerElsewhereRiding(city)),
      CityActivity.verifying => (
        LucideIcons.hourglass,
        Palette.warning,
        l.rideBannerElsewhereVerifying(city),
      ),
      CityActivity.booking => (LucideIcons.clock, Palette.brick, l.rideBannerElsewhereBooked(city)),
    };
    return TintedBanner(
      key: const Key('ride.elsewhere'),
      icon: icon,
      color: color,
      title: title,
      subtitle: l.rideBannerElsewhereBody,
      onTap: () => _show(context, ref, elsewhere.contract, elsewhere.activity),
    );
  }

  Future<void> _show(
    BuildContext context,
    WidgetRef ref,
    String contract,
    CityActivity activity,
  ) async {
    // The map of the new city replaces this one: the router outlives it.
    final router = GoRouter.of(context);
    await switchCity(ref, contract);
    if (activity == CityActivity.ride) unawaited(router.push('/ride'));
  }
}
