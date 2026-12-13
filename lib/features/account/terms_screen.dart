import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/error/failure.dart';
import '../../data/contract/contract.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/account_help.dart';
import '../../state/city.dart';
import '../../state/services.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/failure_view.dart';
import '../../ui/widgets/layout.dart';
import '../activity/document_share.dart';
import 'widgets.dart';

/// The terms of use in force (`GET /cgau/VLS/valid`) and their PDF
/// (`/valid/file`), handed to the share sheet.
class TermsScreen extends ConsumerStatefulWidget {
  const TermsScreen({super.key});

  @override
  ConsumerState<TermsScreen> createState() => _TermsScreenState();
}

class _TermsScreenState extends ConsumerState<TermsScreen> {
  bool _opening = false;

  Future<void> _open(Contract contract, String version) async {
    setState(() => _opening = true);
    try {
      await downloadAndShare(
        context,
        ref,
        fetch: () async =>
            (await ref.read(contractContentApiProvider(contract.name)).validCgauFile()).bytes(),
        filename: 'cgau-${contract.name}-${version.replaceAll(RegExp(r'[^\w.-]'), '_')}.pdf',
        brand: contract.displayName,
      );
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final contract = ref.watch(currentContractProvider);
    if (contract == null) return AccountPage(title: l.helpTermsTitle, children: const []);
    final terms = ref.watch(validTermsProvider(contract.name));
    return AccountPage(
      title: l.helpTermsTitle,
      children: [
        Text(
          l.helpTermsBody(contract.displayName),
          style: TextStyles.body.copyWith(color: Palette.text2),
        ),
        const SizedBox(height: Space.l),
        switch (terms) {
          AsyncValue(value: final t?) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              InfoList(
                children: [
                  FieldRow(
                    label: l.helpTermsTitle,
                    value: [
                      l.helpTermsVersion(t.version),
                      if (t.validityStart case final since?) l.helpTermsSince(longDate(since)),
                    ].join('\n'),
                  ),
                ],
              ),
              const SizedBox(height: Space.l),
              FilledButton.icon(
                key: const Key('terms.open'),
                icon: _opening
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(LucideIcons.fileText, size: 18),
                label: Text(l.helpTermsOpen),
                onPressed: _opening ? null : () => _open(contract, t.version),
              ),
            ],
          ),
          AsyncValue(:final error?) => FailureView(
            failure: AppFailure.from(error),
            brand: contract.displayName,
            onRetry: () => ref.invalidate(validTermsProvider(contract.name)),
          ),
          _ => const Padding(
            padding: EdgeInsets.all(Space.xxxl),
            child: Center(child: CircularProgressIndicator()),
          ),
        },
      ],
    );
  }
}
