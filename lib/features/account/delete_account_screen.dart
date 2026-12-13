import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/account/account_deletion.dart';
import '../../data/contract/contract.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/account_deletion.dart';
import '../../state/city.dart';
import '../../state/session.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/failure_view.dart';
import '../../ui/widgets/layout.dart';
import '../login/sign_out.dart';
import 'links.dart';
import 'widgets.dart';

/// Deletes the account of the city on screen, as the stores require
/// (docs/publication.md §2): what happens, an explicit confirmation, one
/// request, its settled answer (docs/api.md §6.6). The customer service of
/// the city is offered when the request does not go through.
///
/// The account is fixed when the screen opens, so that the answer stays
/// shown after the sign-out it causes.
class DeleteAccountScreen extends ConsumerStatefulWidget {
  const DeleteAccountScreen({super.key});

  @override
  ConsumerState<DeleteAccountScreen> createState() => _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends ConsumerState<DeleteAccountScreen> {
  CityAccount? _account;
  Contract? _contract;
  String? _email;

  Future<void> _confirm(CityAccount account, String brand) async {
    final l = L10n.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.settingsDeleteConfirmTitle(brand)),
        content: Text(l.settingsDeleteConfirmBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l.cancel)),
          FilledButton(
            key: const Key('deleteAccount.confirm'),
            style: _dangerStyle(),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.settingsDeleteConfirm),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await ref.read(accountDeletionFlowProvider(account).notifier).delete();
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    if (_account == null) {
      if (ref.watch(sessionControllerProvider) case SignedIn(
        :final contract,
        :final accountId,
        :final email,
      )) {
        _account = (contract: contract, accountId: accountId);
        _email = email;
        final shown = ref.read(currentContractProvider);
        _contract = shown?.name == contract ? shown : null;
      }
    }
    final account = _account;
    final brand = brandOr(l, _contract?.displayName);
    if (account == null) {
      return AccountPage(
        title: l.settingsDeleteAccount,
        children: [AccountGate(brand: brand, builder: (_) => const SizedBox.shrink())],
      );
    }
    ref.listen(accountDeletionFlowProvider(account), (before, now) {
      // The web login would reopen the deleted account's Keycloak session.
      if (now.outcome is AccountDeleted && before?.outcome is! AccountDeleted) {
        unawaited(ref.read(webLoginCookiesProvider).clear());
      }
    });
    final progress = ref.watch(accountDeletionFlowProvider(account));
    final flow = ref.read(accountDeletionFlowProvider(account).notifier);
    return AccountPage(
      title: l.settingsDeleteAccount,
      children: switch (progress.outcome) {
        AccountDeleted() => [
          EmptyState(
            icon: LucideIcons.circleCheck,
            title: l.settingsDeleteDoneTitle,
            body: l.settingsDeleteDoneBody(brand),
            action: FilledButton(
              key: const Key('deleteAccount.done'),
              onPressed: () => context.go('/account'),
              child: Text(l.ok),
            ),
          ),
        ],
        DeletionUnknown(:final failure) => [
          EmptyState(
            icon: LucideIcons.circleHelp,
            title: l.settingsDeleteUnknownTitle,
            body: l.settingsDeleteUnknownBody(brand),
            action: FilledButton.icon(
              key: const Key('deleteAccount.check'),
              onPressed: progress.mustCheck ? flow.check : null,
              icon: progress.sending
                  ? const _Spinner()
                  : const Icon(LucideIcons.rotateCw, size: 18),
              label: Text(l.settingsDeleteCheck),
            ),
          ),
          Center(child: FailureRef(failure: failure)),
          _Elsewhere(contract: _contract, brand: brand),
        ],
        final outcome => [
          Text(l.settingsDeleteWhich(brand), style: TextStyles.section),
          if (_email case final email?) ...[
            const SizedBox(height: Space.xs),
            Text(email, style: TextStyles.secondary),
          ],
          const SizedBox(height: Space.l),
          _Point(icon: LucideIcons.send, text: l.settingsDeleteOperator(brand)),
          _Point(icon: LucideIcons.ticket, text: l.settingsDeleteLoses),
          _Point(icon: LucideIcons.triangleAlert, text: l.settingsDeleteFinal),
          _Point(icon: LucideIcons.logOut, text: l.settingsDeleteSignOut(brand)),
          const SizedBox(height: Space.xl),
          if (outcome case DeletionRefused(:final failure)) ...[
            FailureBanner(failure: failure, brand: brand),
            const SizedBox(height: Space.l),
          ],
          if (outcome is DeletionNotApplied) ...[
            _Notice(
              title: l.settingsDeleteNotAppliedTitle,
              body: l.settingsDeleteNotAppliedBody(brand),
            ),
            const SizedBox(height: Space.l),
          ],
          FilledButton.icon(
            key: const Key('deleteAccount.send'),
            style: _dangerStyle(),
            onPressed: progress.canSend ? () => _confirm(account, brand) : null,
            icon: progress.sending ? const _Spinner() : const Icon(LucideIcons.trash2, size: 18),
            label: Text(
              progress.sending ? l.settingsDeleteSending : l.settingsDeleteAction(brand),
              textAlign: TextAlign.center,
            ),
          ),
          if (outcome != null) _Elsewhere(contract: _contract, brand: brand),
        ],
      },
    );
  }
}

ButtonStyle _dangerStyle() =>
    FilledButton.styleFrom(backgroundColor: Palette.danger, foregroundColor: Palette.ink);

class _Spinner extends StatelessWidget {
  const _Spinner();

  @override
  Widget build(BuildContext context) =>
      const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2));
}

/// One consequence of the deletion: an icon and a sentence, not tappable.
class _Point extends StatelessWidget {
  const _Point({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: Space.m),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: Palette.text2),
        const SizedBox(width: Space.m),
        Expanded(child: Text(text, style: TextStyles.body)),
      ],
    ),
  );
}

/// A settled answer worth reading before trying again.
class _Notice extends StatelessWidget {
  const _Notice({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(Space.l),
    decoration: BoxDecoration(
      color: Palette.field,
      borderRadius: BorderRadius.circular(Radii.tile),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(LucideIcons.circleAlert, color: Palette.danger, size: 20),
        const SizedBox(width: Space.m),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: TextStyles.bodyStrong),
              const SizedBox(height: 2),
              Text(body, style: TextStyles.secondary),
            ],
          ),
        ),
      ],
    ),
  );
}

/// The way around the app: the customer service and the site of the city,
/// from the contract (`crc.mail.to`, `crc.phone`, `url`).
class _Elsewhere extends StatelessWidget {
  const _Elsewhere({required this.contract, required this.brand});

  final Contract? contract;
  final String brand;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final mail = contract?.supportMail ?? '';
    final phone = contract?.supportPhone ?? '';
    final site = Uri.tryParse(contract?.url ?? '');
    final hasSite = site != null && site.scheme == 'https' && site.host.isNotEmpty;
    if (mail.isEmpty && phone.isEmpty && !hasSite) return const SizedBox.shrink();
    final external = Icon(LucideIcons.externalLink, size: 18, color: Palette.text2);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: Space.xl),
        Text(l.settingsDeleteElsewhere(brand), style: TextStyles.secondary),
        const SizedBox(height: Space.m),
        InfoList(
          children: [
            if (mail.isNotEmpty)
              MenuRow(
                key: const Key('deleteAccount.mail'),
                icon: LucideIcons.mail,
                title: l.helpContactEmail,
                trailing: external,
                onTap: () => openExternal(context, mailUri(mail)),
              ),
            if (phone.isNotEmpty)
              MenuRow(
                icon: LucideIcons.phone,
                title: l.helpContactPhone,
                trailing: external,
                onTap: () => openExternal(context, phoneUri(phone)),
              ),
            if (hasSite)
              MenuRow(
                key: const Key('deleteAccount.site'),
                icon: LucideIcons.globe,
                title: l.settingsDeleteSite(brand),
                trailing: external,
                onTap: () => openExternal(context, site),
              ),
          ],
        ),
      ],
    );
  }
}
