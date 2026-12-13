import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import 'layout.dart';

/// What an account screen shows to a signed-out user: one button to the
/// login screen, which comes back here once signed in.
class SignInRequired extends StatelessWidget {
  const SignInRequired({super.key, required this.brand, this.body});

  /// Commercial name of the service (`vélôToulouse`).
  final String brand;

  /// Replaces the generic explanation.
  final String? body;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return EmptyState(
      icon: LucideIcons.userRound,
      title: l.signInRequiredTitle,
      body: body ?? l.signInRequiredBody(brand),
      action: FilledButton(onPressed: () => context.push('/login'), child: Text(l.signIn)),
    );
  }
}
