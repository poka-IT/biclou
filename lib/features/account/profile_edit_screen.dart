import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/error/failure.dart';
import '../../data/account/models/account.dart';
import '../../data/api/api_client.dart';
import '../../domain/account_profile.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/account.dart';
import '../../state/account_profile_edit.dart';
import '../../state/city.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/failure_view.dart';
import 'widgets.dart';

/// The profile form: sends only the changed fields (`PATCH /accounts/{id}`
/// with [profilePatch]), checked first by [checkProfile].
class ProfileEditScreen extends ConsumerWidget {
  const ProfileEditScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final brand = brandOr(l, ref.watch(currentContractProvider)?.displayName);
    final profile = ref.watch(accountProfileProvider);
    return AccountGate(
      brand: brand,
      builder: (_) => switch (profile) {
        // Keyed on the id: another account means another form.
        AsyncValue(value: final Account a) => _EditForm(
          key: ValueKey(a.id),
          original: a,
          brand: brand,
        ),
        AsyncValue(:final error?) => AccountPage(
          title: l.accountEditTitle,
          children: [
            FailureView(
              failure: AppFailure.from(error),
              brand: brand,
              onRetry: () => ref.invalidate(accountProfileProvider),
            ),
          ],
        ),
        _ => AccountPage(
          title: l.accountEditTitle,
          children: const [Center(child: CircularProgressIndicator())],
        ),
      },
    );
  }
}

class _EditForm extends ConsumerStatefulWidget {
  const _EditForm({super.key, required this.original, required this.brand});

  final Account original;
  final String brand;

  @override
  ConsumerState<_EditForm> createState() => _EditFormState();
}

class _EditFormState extends ConsumerState<_EditForm> {
  late final ProfileDraft _start = ProfileDraft.of(widget.original);
  late final _first = TextEditingController(text: _start.firstName);
  late final _last = TextEditingController(text: _start.lastName);
  late final _phone = TextEditingController(text: _start.phone);
  late final _street = TextEditingController(text: _start.addressName);
  late final _complement = TextEditingController(text: _start.addressComplement);
  late final _zip = TextEditingController(text: _start.zipCode);
  late final _city = TextEditingController(text: _start.city);
  late String? _sex = _start.sex;
  late String? _birth = _start.birthDate;
  Map<ProfileField, ProfileIssue> _issues = const {};
  bool _leaving = false;

  @override
  void dispose() {
    for (final c in [_first, _last, _phone, _street, _complement, _zip, _city]) {
      c.dispose();
    }
    super.dispose();
  }

  ProfileDraft get _draft => _start.copyWith(
    firstName: _first.text,
    lastName: _last.text,
    sex: _sex,
    birthDate: _birth,
    phone: _phone.text,
    addressName: _street.text,
    addressComplement: _complement.text,
    zipCode: _zip.text,
    city: _city.text,
  );

  bool get _dirty => !profilePatch(widget.original, _draft).isEmpty;

  String? _error(L10n l, ProfileField f) => switch (_issues[f]) {
    ProfileIssue.required => l.accountEditRequired,
    ProfileIssue.invalid =>
      f == ProfileField.phone ? l.accountEditPhoneInvalid : l.accountEditDateInvalid,
    null => null,
  };

  Future<void> _save() async {
    final l = L10n.of(context);
    final draft = _draft;
    final issues = checkProfile(widget.original, draft, today: clock.now());
    setState(() => _issues = issues);
    if (issues.isNotEmpty) return;
    final patch = profilePatch(widget.original, draft);
    final messenger = ScaffoldMessenger.of(context);
    if (patch.isEmpty) {
      messenger.showSnackBar(SnackBar(content: Text(l.accountEditNoChange)));
      context.pop();
      return;
    }
    final result = await ref.read(profileSaverProvider.notifier).save(patch);
    if (!mounted) return;
    switch (result) {
      case WriteOk():
        messenger.showSnackBar(SnackBar(content: Text(l.accountEditSaved)));
        context.pop();
      case WriteFailed(:final failure):
        showFailureSnack(context, failure, brand: widget.brand);
    }
  }

  Future<void> _pickBirth() async {
    final now = clock.now();
    final current = DateTime.tryParse(_birth ?? '');
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? DateTime(now.year - 30),
      firstDate: DateTime(1900),
      lastDate: DateTime(now.year, now.month, now.day).subtract(const Duration(days: 1)),
      initialEntryMode: DatePickerEntryMode.input,
      locale: const Locale('fr'),
    );
    if (picked == null) return;
    String two(int n) => n.toString().padLeft(2, '0');
    setState(() => _birth = '${picked.year}-${two(picked.month)}-${two(picked.day)}');
  }

  Future<bool> _confirmDiscard() async {
    final l = L10n.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.accountEditDiscardTitle),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l.cancel)),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.accountEditDiscard),
          ),
        ],
      ),
    );
    return ok ?? false;
  }

  Widget _field(
    L10n l,
    TextEditingController c,
    String label, {
    ProfileField? field,
    TextInputType? keyboard,
    List<String>? autofill,
    String? hint,
    TextCapitalization caps = TextCapitalization.words,
    List<TextInputFormatter>? formatters,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: Space.m),
    child: TextField(
      controller: c,
      keyboardType: keyboard,
      textCapitalization: caps,
      autofillHints: autofill,
      inputFormatters: formatters,
      textInputAction: TextInputAction.next,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        errorText: field == null ? null : _error(l, field),
      ),
      onChanged: (_) => setState(() {}),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final saving = ref.watch(profileSaverProvider);
    final birth = DateTime.tryParse(_birth ?? '');
    final birthError = _error(l, ProfileField.birthDate);
    return PopScope(
      canPop: _leaving || saving || !_dirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop || !await _confirmDiscard() || !mounted) return;
        // Pop once the rebuilt PopScope lets it through.
        setState(() => _leaving = true);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) context.pop();
        });
      },
      child: AccountPage(
        title: l.accountEditTitle,
        children: [
          AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l.accountEditSex, style: TextStyles.secondary),
                const SizedBox(height: Space.s),
                SegmentedButton<String>(
                  segments: [
                    ButtonSegment(value: 'F', label: Text(l.accountEditSexF)),
                    ButtonSegment(value: 'M', label: Text(l.accountEditSexM)),
                  ],
                  selected: {if (_sex == 'F' || _sex == 'M') _sex!},
                  emptySelectionAllowed: true,
                  showSelectedIcon: false,
                  onSelectionChanged: (s) =>
                      setState(() => _sex = s.isEmpty ? _start.sex : s.first),
                ),
                const SizedBox(height: Space.l),
                _field(
                  l,
                  _first,
                  l.accountEditFirstName,
                  field: ProfileField.firstName,
                  autofill: const [AutofillHints.givenName],
                ),
                _field(
                  l,
                  _last,
                  l.accountEditLastName,
                  field: ProfileField.lastName,
                  autofill: const [AutofillHints.familyName],
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: Space.m),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(Radii.tile),
                    onTap: _pickBirth,
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: l.accountEditBirthDate,
                        errorText: birthError,
                        suffixIcon: const Icon(LucideIcons.calendar, size: 20),
                      ),
                      child: Text(
                        birth == null
                            ? l.accountEditBirthDatePick
                            : longDate(DateTime(birth.year, birth.month, birth.day)),
                        style: TextStyles.body.copyWith(
                          color: birth == null ? Palette.muted : Palette.text,
                        ),
                      ),
                    ),
                  ),
                ),
                _field(
                  l,
                  _phone,
                  l.accountEditPhone,
                  field: ProfileField.phone,
                  keyboard: TextInputType.phone,
                  autofill: const [AutofillHints.telephoneNumber],
                  hint: l.accountEditPhoneHint,
                  caps: TextCapitalization.none,
                ),
                const SizedBox(height: Space.s),
                _field(
                  l,
                  _street,
                  l.accountEditStreet,
                  autofill: const [AutofillHints.streetAddressLine1],
                  caps: TextCapitalization.sentences,
                ),
                _field(
                  l,
                  _complement,
                  l.accountEditComplement,
                  autofill: const [AutofillHints.streetAddressLine2],
                  caps: TextCapitalization.sentences,
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 2,
                      child: _field(
                        l,
                        _zip,
                        l.accountEditZip,
                        keyboard: TextInputType.number,
                        autofill: const [AutofillHints.postalCode],
                        caps: TextCapitalization.characters,
                      ),
                    ),
                    const SizedBox(width: Space.m),
                    Expanded(
                      flex: 3,
                      child: _field(
                        l,
                        _city,
                        l.accountEditCity,
                        autofill: const [AutofillHints.addressCity],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: Space.l),
          FilledButton(
            key: const Key('profile.save'),
            onPressed: saving ? null : _save,
            child: saving
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  )
                : Text(l.accountEditSave),
          ),
        ],
      ),
    );
  }
}
