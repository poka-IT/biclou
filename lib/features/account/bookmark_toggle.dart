import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/api/api_client.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/account_bookmarks.dart';
import '../../state/session.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/failure_view.dart';

/// The heart of a station sheet: adds or removes [station] from the
/// favourites of the signed-in account. Signed out, it opens the login.
/// A 44 pt round button, labelled for screen readers.
class BookmarkToggle extends ConsumerWidget {
  const BookmarkToggle({super.key, required this.station, this.brand});

  /// Station number.
  final int station;

  /// Service name for failure texts (`vélôToulouse`).
  final String? brand;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final signedIn = ref.watch(sessionControllerProvider) is SignedIn;
    final list = signedIn ? ref.watch(stationBookmarksProvider).value : null;
    final on = list?.contains(station) ?? false;
    final label = on ? l.accountBookmarkRemove : l.accountBookmarkAdd;

    Future<void> tap() async {
      if (!signedIn) {
        await context.push('/login');
        return;
      }
      final result = await ref.read(stationBookmarksProvider.notifier).toggle(station);
      if (result case WriteFailed(:final failure) when context.mounted) {
        showFailureSnack(context, failure, brand: brand);
      }
    }

    return Semantics(
      container: true,
      button: true,
      toggled: on,
      label: label,
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        child: Material(
          // Lucide has no filled heart: "on" is the brick heart on a brick
          // tint, so the state never rests on colour alone.
          color: on
              ? Color.alphaBlend(Palette.brick.withValues(alpha: 0.22), Palette.card)
              : Palette.field,
          shape: CircleBorder(side: on ? const BorderSide(color: Palette.brick) : BorderSide.none),
          child: InkWell(
            key: Key('bookmark.$station'),
            customBorder: const CircleBorder(),
            onTap: signedIn && list == null ? null : tap,
            child: SizedBox.square(
              dimension: Space.touch,
              child: Icon(
                LucideIcons.heart,
                size: 20,
                color: on ? Palette.brickLight : Palette.text,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
