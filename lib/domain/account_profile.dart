import '../data/account/models/account.dart';

/// The editable fields of the profile form, as typed. Text fields are never
/// null: an absent value is the empty string.
final class ProfileDraft {
  const ProfileDraft({
    this.firstName = '',
    this.lastName = '',
    this.sex,
    this.birthDate,
    this.phone = '',
    this.addressName = '',
    this.addressComplement = '',
    this.zipCode = '',
    this.city = '',
    this.country,
  });

  factory ProfileDraft.of(Account a) => ProfileDraft(
    firstName: a.firstName ?? '',
    lastName: a.lastName ?? '',
    sex: a.sex,
    birthDate: a.birthDate,
    phone: a.phoneNumber ?? '',
    addressName: a.address?.name ?? '',
    addressComplement: a.address?.complement ?? '',
    zipCode: a.zipCode ?? '',
    city: a.city ?? '',
    country: a.country,
  );

  final String firstName;
  final String lastName;

  /// `M`, `F`, or whatever the account holds (`UNKNOWN` on a new account).
  final String? sex;

  /// `yyyy-MM-dd`.
  final String? birthDate;
  final String phone;
  final String addressName;
  final String addressComplement;
  final String zipCode;
  final String city;

  /// ISO country code as the API holds it (`FR`). Not edited by the form;
  /// gives the dial code of a national phone number.
  final String? country;

  ProfileDraft copyWith({
    String? firstName,
    String? lastName,
    String? sex,
    String? birthDate,
    String? phone,
    String? addressName,
    String? addressComplement,
    String? zipCode,
    String? city,
  }) => ProfileDraft(
    firstName: firstName ?? this.firstName,
    lastName: lastName ?? this.lastName,
    sex: sex ?? this.sex,
    birthDate: birthDate ?? this.birthDate,
    phone: phone ?? this.phone,
    addressName: addressName ?? this.addressName,
    addressComplement: addressComplement ?? this.addressComplement,
    zipCode: zipCode ?? this.zipCode,
    city: city ?? this.city,
    country: country,
  );
}

String _t(String? v) => v?.trim() ?? '';

/// The `PATCH /accounts/{id}` body that turns [original] into [draft]:
/// only the fields whose trimmed value changed (docs/api.md §5.5, "corps
/// partiel"). A changed street or complement sends the whole address
/// object; the phone goes out in international form.
AccountPatch profilePatch(Account original, ProfileDraft draft) {
  String? changed(String? before, String after) => _t(before) == _t(after) ? null : _t(after);

  final country = draft.country ?? original.country;
  final phoneBefore = normalizePhone(original.phoneNumber ?? '', country: country);
  final phoneAfter = normalizePhone(draft.phone, country: country);
  final addressChanged =
      _t(original.address?.name) != _t(draft.addressName) ||
      _t(original.address?.complement) != _t(draft.addressComplement);
  final sex = draft.sex;
  return AccountPatch(
    firstName: changed(original.firstName, draft.firstName),
    lastName: changed(original.lastName, draft.lastName),
    sex: sex != null && sex != original.sex ? sex : null,
    birthDate: draft.birthDate == null ? null : changed(original.birthDate, draft.birthDate!),
    phoneNumber: phoneBefore == phoneAfter ? null : phoneAfter,
    zipCode: changed(original.zipCode, draft.zipCode),
    city: changed(original.city, draft.city),
    address: addressChanged
        ? PostalAddress(name: _t(draft.addressName), complement: _t(draft.addressComplement))
        : null,
  );
}

/// Dial codes of the countries of the 21 contracts (docs/api.md §8.1).
const _dialCodes = {
  'FR': '33',
  'BE': '32',
  'ES': '34',
  'LU': '352',
  'NO': '47',
  'SE': '46',
  'SI': '386',
  'LT': '370',
  'IE': '353',
  'JP': '81',
  'AT': '43',
};

/// The phone number in the international form the API validates
/// (`+33612345678`, docs/api.md §5.5): separators dropped, `00` read as
/// `+`, and a national number (leading `0`) prefixed with the dial code of
/// [country] when it is known. Anything else is returned without
/// separators, for [checkProfile] to refuse.
String normalizePhone(String raw, {String? country}) {
  var v = raw.replaceAll(RegExp(r'[\s.\-()/]'), '');
  if (v.startsWith('00')) v = '+${v.substring(2)}';
  if (v.startsWith('0') && !v.startsWith('00')) {
    final dial = _dialCodes[country?.toUpperCase()];
    if (dial != null) v = '+$dial${v.substring(1)}';
  }
  return v;
}

final _international = RegExp(r'^\+\d{8,15}$');

/// The fields of the form.
enum ProfileField { firstName, lastName, birthDate, phone }

enum ProfileIssue {
  /// The field held a value and was emptied.
  required,

  /// The value is not accepted (phone not international, impossible date).
  invalid,
}

/// Checks [draft] before sending. A field the account already holds
/// cannot be emptied; an empty field of a new account is left alone.
Map<ProfileField, ProfileIssue> checkProfile(
  Account original,
  ProfileDraft draft, {
  required DateTime today,
}) {
  final issues = <ProfileField, ProfileIssue>{};
  void required(ProfileField f, String? before, String? after) {
    if (_t(before).isNotEmpty && _t(after).isEmpty) issues[f] = ProfileIssue.required;
  }

  required(ProfileField.firstName, original.firstName, draft.firstName);
  required(ProfileField.lastName, original.lastName, draft.lastName);
  required(ProfileField.phone, original.phoneNumber, draft.phone);
  required(ProfileField.birthDate, original.birthDate, draft.birthDate);

  final phone = normalizePhone(draft.phone, country: draft.country ?? original.country);
  if (phone.isNotEmpty && !_international.hasMatch(phone)) {
    issues[ProfileField.phone] = ProfileIssue.invalid;
  }

  final birth = draft.birthDate;
  if (birth != null && birth.trim().isNotEmpty && !_isPastDate(birth.trim(), today)) {
    issues[ProfileField.birthDate] = ProfileIssue.invalid;
  }
  return issues;
}

final _isoDate = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

bool _isPastDate(String v, DateTime today) {
  final m = _isoDate.firstMatch(v);
  if (m == null) return false;
  final y = int.parse(m[1]!);
  final mo = int.parse(m[2]!);
  final d = int.parse(m[3]!);
  final date = DateTime(y, mo, d);
  // DateTime rolls 2001-02-29 over to March 1st: an impossible date.
  if (date.year != y || date.month != mo || date.day != d) return false;
  return y >= 1900 && date.isBefore(DateTime(today.year, today.month, today.day));
}

/// Whether [account] holds every value of [patch]: the re-read that settles
/// an uncertain profile write (docs/api.md §4.4).
bool patchApplied(Account account, AccountPatch patch) {
  bool same(String? sent, String? read) => sent == null || _t(sent) == _t(read);
  final address = patch.address;
  return same(patch.firstName, account.firstName) &&
      same(patch.lastName, account.lastName) &&
      same(patch.sex, account.sex) &&
      same(patch.birthDate, account.birthDate) &&
      same(patch.country, account.country) &&
      same(patch.zipCode, account.zipCode) &&
      same(patch.city, account.city) &&
      same(patch.phoneNumber, account.phoneNumber) &&
      (address == null ||
          (same(address.name ?? '', account.address?.name) &&
              same(address.complement ?? '', account.address?.complement)));
}
