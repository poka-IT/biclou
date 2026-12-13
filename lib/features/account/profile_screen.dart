import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/error/failure.dart';
import '../../data/account/models/account.dart';
import '../../domain/account_summary.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/account.dart';
import '../../state/city.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/chips.dart';
import '../../ui/widgets/failure_view.dart';
import '../../ui/widgets/layout.dart';
import 'widgets.dart';

/// Personal information (mockup 12, first card). E-mail and phone are
/// masked, as the mockup shows them; every row opens the edit form, except
/// the e-mail, which is the login identifier.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final brand = brandOr(l, ref.watch(currentContractProvider)?.displayName);
    return AccountPage(
      title: l.accountProfileTitle,
      actions: [
        RoundIconButton(
          icon: LucideIcons.pencil,
          tooltip: l.accountProfileEdit,
          onTap: () => context.push('/account/profile/edit'),
        ),
      ],
      children: [
        AccountGate(
          brand: brand,
          builder: (context) {
            final profile = ref.watch(accountProfileProvider);
            return switch (profile) {
              AsyncValue(value: final Account a) => _Details(account: a),
              AsyncValue(:final error?) => FailureView(
                failure: AppFailure.from(error),
                brand: brand,
                onRetry: () => ref.invalidate(accountProfileProvider),
              ),
              _ => const Padding(
                padding: EdgeInsets.all(Space.xxxl),
                child: Center(child: CircularProgressIndicator()),
              ),
            };
          },
        ),
      ],
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({required this.account});

  final Account account;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    void edit() => context.push('/account/profile/edit');
    String? text(String? s) => s == null || s.trim().isEmpty ? null : s.trim();
    final name = text([account.firstName, account.lastName].whereType<String>().join(' '));
    final email = text(account.email);
    final phone = text(account.phoneNumber);
    final birth = text(account.birthDate);
    final street = text(account.address?.name);
    final address = street == null
        ? null
        : [
            street,
            ?text(account.address?.complement),
            text([account.zipCode, account.city].whereType<String>().join(' ')),
          ].whereType<String>().join(', ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!account.isComplete && account.completion != null) ...[
          TintedBanner(
            icon: LucideIcons.userPen,
            title: l.accountProfileIncomplete,
            color: Palette.warning,
            onTap: edit,
          ),
          const SizedBox(height: Space.l),
        ],
        InfoList(
          children: [
            FieldRow(
              label: l.accountProfileName,
              value: name ?? l.accountProfileEmpty,
              muted: name == null,
              onTap: edit,
            ),
            FieldRow(
              label: l.accountProfileEmail,
              value: email == null ? l.accountProfileEmpty : maskEmail(email),
              muted: email == null,
            ),
            FieldRow(
              label: l.accountProfilePhone,
              value: phone == null ? l.accountProfileEmpty : maskPhone(phone),
              muted: phone == null,
              onTap: edit,
            ),
            FieldRow(
              label: l.accountProfileBirthDate,
              value: birth == null ? l.accountProfileEmpty : _birth(birth),
              muted: birth == null,
              onTap: edit,
            ),
            FieldRow(
              label: l.accountProfileAddress,
              value: address ?? l.accountProfileEmpty,
              muted: address == null,
              badge: address == null
                  ? StateChip(l.accountProfileToComplete, tone: ChipTone.warning)
                  : null,
              onTap: edit,
            ),
          ],
        ),
        const SizedBox(height: Space.m),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.xs),
          child: Text(l.accountProfileEmailNote, style: TextStyles.secondary),
        ),
      ],
    );
  }

  /// `1990-04-02` -> `2 avril 1990`; any other text as is.
  static String _birth(String iso) {
    final d = DateTime.tryParse(iso);
    return d == null ? iso : longDate(DateTime(d.year, d.month, d.day));
  }
}
