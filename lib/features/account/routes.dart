import 'package:collection/collection.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/account/models/content.dart';
import '../city/city_scoped.dart';
import 'account_screen.dart';
import 'bookmarks_screen.dart';
import 'contact_screen.dart';
import 'delete_account_screen.dart';
import 'diagnostics_screen.dart';
import 'help_screen.dart';
import 'profile_edit_screen.dart';
import 'profile_screen.dart';
import 'rewards_screen.dart';
import 'settings_screen.dart';
import 'terms_screen.dart';

GoRoute _child(
  String path,
  Widget Function(GoRouterState state) screen, {
  List<RouteBase> routes = const [],
}) => GoRoute(
  path: path,
  builder: (_, state) => CityScoped(builder: (_) => screen(state)),
  routes: routes,
);

/// Routes of the account tab (branch 4 of the shell):
///
/// - `/account`: home (mockup 07);
/// - `/account/profile`, `/account/profile/edit`: personal information;
/// - `/account/settings`: city, devices, diagnostics, sign out (mockup 12);
/// - `/account/settings/delete`: delete the account of the city on screen;
/// - `/account/rewards`: points and referral (mockup 10);
/// - `/account/bookmarks`: favourite stations;
/// - `/account/help`, `/account/help/faq/<RIDE|ABO|PAY|VLS|PARKING|REWARDS>`,
///   `/account/help/contact`, `/account/help/terms` (mockup 13);
/// - `/account/diagnostics`: build, session, log and its export.
final accountRoutes = <RouteBase>[
  GoRoute(
    path: '/account',
    builder: (_, _) => CityScoped(builder: (_) => const AccountScreen()),
    routes: [
      _child(
        'profile',
        (_) => const ProfileScreen(),
        routes: [_child('edit', (_) => const ProfileEditScreen())],
      ),
      _child(
        'settings',
        (_) => const SettingsScreen(),
        routes: [_child('delete', (_) => const DeleteAccountScreen())],
      ),
      _child('rewards', (_) => const RewardsScreen()),
      _child('bookmarks', (_) => const BookmarksScreen()),
      _child(
        'help',
        (_) => const HelpScreen(),
        routes: [
          _child('faq/:topic', (state) {
            final topic = FaqTopic.values.firstWhereOrNull(
              (t) => t.api == state.pathParameters['topic'],
            );
            return topic == null ? const HelpScreen() : FaqScreen(topic: topic);
          }),
          _child('contact', (_) => const ContactScreen()),
          _child('terms', (_) => const TermsScreen()),
        ],
      ),
      _child('diagnostics', (_) => const DiagnosticsScreen()),
    ],
  ),
];
