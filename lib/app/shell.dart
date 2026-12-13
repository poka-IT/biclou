import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';
import '../ui/theme/tokens.dart';
import '../ui/widgets/layout.dart';

/// The four tabs: Carte, Activité, Offres, Compte. Inactive branches are
/// kept alive by go_router and paused (TickerMode), so their providers stop
/// polling.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return Scaffold(
      body: shell,
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: Palette.card)),
        ),
        child: NavigationBar(
          // Short screens: 56 instead of the theme's 68, icon and label
          // still whole, each tab far wider than Space.touch.
          height: isCompactScreen(context) ? 56 : null,
          selectedIndex: shell.currentIndex,
          onDestinationSelected: (i) => shell.goBranch(i, initialLocation: i == shell.currentIndex),
          destinations: [
            NavigationDestination(icon: const Icon(LucideIcons.map), label: l.navMap),
            NavigationDestination(icon: const Icon(LucideIcons.clock), label: l.navActivity),
            NavigationDestination(icon: const Icon(LucideIcons.tag), label: l.navOffers),
            NavigationDestination(icon: const Icon(LucideIcons.user), label: l.navAccount),
          ],
        ),
      ),
    );
  }
}
