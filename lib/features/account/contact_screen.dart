import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/account/models/support.dart';
import '../../data/api/api_client.dart';
import '../../domain/account_help.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/account_help.dart';
import '../../state/city.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/failure_view.dart';
import '../../ui/widgets/layout.dart';
import 'links.dart';
import 'widgets.dart';

/// Complaint types offered by the form, in display order.
const contactTypes = [ComplaintType.trip, ComplaintType.subscription, ComplaintType.payment];

String complaintLabel(L10n l, ComplaintType t) => switch (t) {
  ComplaintType.trip => l.helpComplaintTrip,
  ComplaintType.subscription => l.helpComplaintSubscription,
  ComplaintType.payment => l.helpComplaintPayment,
  ComplaintType.parking => l.helpComplaintParking,
};

/// "Écrire au service client": `POST /accounts/{id}/mail` (docs/api.md §5.12).
class ContactScreen extends ConsumerWidget {
  const ContactScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final brand = brandOr(l, ref.watch(currentContractProvider)?.displayName);
    return AccountPage(
      title: l.helpContactTitle,
      children: [
        AccountGate(
          brand: brand,
          builder: (_) => _ContactForm(brand: brand),
        ),
      ],
    );
  }
}

class _ContactForm extends ConsumerStatefulWidget {
  const _ContactForm({required this.brand});

  final String brand;

  @override
  ConsumerState<_ContactForm> createState() => _ContactFormState();
}

class _ContactFormState extends ConsumerState<_ContactForm> {
  final _message = TextEditingController();
  ComplaintType _type = ComplaintType.trip;
  SupportMessageIssue? _issue;
  bool _sent = false;
  WriteFailed<void>? _uncertain;

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  String? _issueText(L10n l) => switch (_issue) {
    null => null,
    SupportMessageIssue.empty => l.helpContactEmpty,
    SupportMessageIssue.tooShort => l.helpContactShort(supportMessageMin),
    SupportMessageIssue.tooLong => l.helpContactLong(supportMessageMax),
  };

  Future<void> _send() async {
    final issue = checkSupportMessage(_message.text);
    setState(() => _issue = issue);
    if (issue != null) return;
    FocusScope.of(context).unfocus();
    final result = await ref
        .read(supportSenderProvider.notifier)
        .send(SupportMessage(complaintType: _type, message: _message.text.trim()));
    if (!mounted) return;
    switch (result) {
      case WriteOk():
        setState(() => _sent = true);
      case WriteFailed(certain: true, :final failure):
        showFailureSnack(context, failure, brand: widget.brand);
      case final WriteFailed<void> uncertain:
        setState(() => _uncertain = uncertain);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final sending = ref.watch(supportSenderProvider);
    final contract = ref.watch(currentContractProvider);
    final phone = contract?.supportPhone;
    if (_sent) {
      return EmptyState(
        icon: LucideIcons.mailCheck,
        title: l.helpContactSentTitle,
        body: l.helpContactSentBody(widget.brand),
        action: FilledButton(onPressed: () => context.pop(), child: Text(l.close)),
      );
    }
    if (_uncertain case final failed?) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TintedBanner(
            icon: LucideIcons.triangleAlert,
            color: Palette.warning,
            title: l.helpContactUncertain,
          ),
          const SizedBox(height: Space.m),
          FailureRef(failure: failed.failure),
          if (phone != null && phone.isNotEmpty) ...[
            const SizedBox(height: Space.l),
            OutlinedButton.icon(
              icon: const Icon(LucideIcons.phone, size: 18),
              label: Text(l.loginCallSupport),
              onPressed: () => openExternal(context, phoneUri(phone)),
            ),
          ],
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l.helpContactIntro(widget.brand),
          style: TextStyles.body.copyWith(color: Palette.text2),
        ),
        AccountSection(l.helpContactType),
        Wrap(
          spacing: Space.s,
          runSpacing: Space.s,
          children: [
            for (final t in contactTypes)
              ChoiceChip(
                key: Key('contact.type.${t.api}'),
                label: Text(complaintLabel(l, t)),
                selected: _type == t,
                materialTapTargetSize: MaterialTapTargetSize.padded,
                onSelected: sending ? null : (_) => setState(() => _type = t),
              ),
          ],
        ),
        AccountSection(l.helpContactMessage),
        TextField(
          key: const Key('contact.message'),
          controller: _message,
          enabled: !sending,
          minLines: 6,
          maxLines: 12,
          maxLength: supportMessageMax,
          keyboardType: TextInputType.multiline,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(hintText: l.helpContactMessageHint, errorText: _issueText(l)),
          onChanged: (_) {
            if (_issue != null) setState(() => _issue = null);
          },
        ),
        const SizedBox(height: Space.l),
        FilledButton(
          key: const Key('contact.send'),
          onPressed: sending ? null : _send,
          child: sending
              ? const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(l.helpContactSend),
        ),
      ],
    );
  }
}
