import 'package:biclou/data/account/models/account.dart';
import 'package:biclou/domain/account_profile.dart';
import 'package:flutter_test/flutter_test.dart';

const _account = Account(
  id: 'acc-1',
  firstName: 'Ana',
  lastName: 'Martin',
  sex: 'F',
  phoneNumber: '+33612345678',
  birthDate: '1990-04-02',
  address: PostalAddress(name: '1 rue Alsace', complement: null),
  zipCode: '31000',
  city: 'Toulouse',
  country: 'FR',
);

final _today = DateTime(2026, 12, 12);

void main() {
  group('ProfileDraft.of', () {
    test('copies the editable fields, missing ones as empty text', () {
      final d = ProfileDraft.of(const Account(id: 'x'));
      expect(d.firstName, '');
      expect(d.addressName, '');
      expect(d.birthDate, isNull);
      final full = ProfileDraft.of(_account);
      expect(full.firstName, 'Ana');
      expect(full.addressName, '1 rue Alsace');
      expect(full.addressComplement, '');
    });
  });

  group('profilePatch', () {
    test('an untouched draft sends nothing', () {
      expect(profilePatch(_account, ProfileDraft.of(_account)).isEmpty, isTrue);
    });

    test('sends only the changed fields, trimmed', () {
      final draft = ProfileDraft.of(_account).copyWith(firstName: ' Anaïs ', city: 'Blagnac');
      expect(profilePatch(_account, draft).toJson(), {'firstName': 'Anaïs', 'city': 'Blagnac'});
    });

    test('spaces added around an unchanged value are not a change', () {
      final draft = ProfileDraft.of(_account).copyWith(lastName: '  Martin ');
      expect(profilePatch(_account, draft).isEmpty, isTrue);
    });

    test('a changed street sends the whole address object', () {
      final draft = ProfileDraft.of(_account).copyWith(addressComplement: 'Bât. B');
      expect(profilePatch(_account, draft).toJson(), {
        'address': {'name': '1 rue Alsace', 'complement': 'Bât. B'},
      });
    });

    test('the phone goes out in international form', () {
      final draft = ProfileDraft.of(_account).copyWith(phone: '06 98 76 54 32');
      expect(profilePatch(_account, draft).phoneNumber, '+33698765432');
    });

    test('the same phone written differently is not a change', () {
      final draft = ProfileDraft.of(_account).copyWith(phone: '06 12 34 56 78');
      expect(profilePatch(_account, draft).isEmpty, isTrue);
    });

    test('fills a new account (nothing set before)', () {
      const blank = Account(id: 'x', sex: 'UNKNOWN');
      final draft = ProfileDraft.of(blank).copyWith(
        firstName: 'Léo',
        lastName: 'Petit',
        sex: 'M',
        birthDate: '2001-09-30',
        phone: '+32 470 12 34 56',
      );
      expect(profilePatch(blank, draft).toJson(), {
        'sex': 'M',
        'firstName': 'Léo',
        'lastName': 'Petit',
        'birthDate': '2001-09-30',
        'phoneNumber': '+32470123456',
      });
    });

    test('clearing the zip code sends an empty value', () {
      final draft = ProfileDraft.of(_account).copyWith(zipCode: ' ');
      expect(profilePatch(_account, draft).toJson(), {'zipCode': ''});
    });
  });

  group('normalizePhone', () {
    test('drops separators', () {
      expect(normalizePhone('+33 6.12-34 (56) 78'), '+33612345678');
    });

    test('00 becomes +', () {
      expect(normalizePhone('0033612345678'), '+33612345678');
    });

    test('a national number takes the dial code of the country', () {
      expect(normalizePhone('0612345678', country: 'FR'), '+33612345678');
      expect(normalizePhone('0470123456', country: 'BE'), '+32470123456');
    });

    test('a national number of an unknown country is left as typed', () {
      expect(normalizePhone('0612345678', country: 'ZZ'), '0612345678');
      expect(normalizePhone('0612345678'), '0612345678');
    });

    test('empty stays empty', () {
      expect(normalizePhone('  '), '');
    });
  });

  group('checkProfile', () {
    test('a complete draft passes', () {
      expect(checkProfile(_account, ProfileDraft.of(_account), today: _today), isEmpty);
    });

    test('names and phone cannot be cleared once set', () {
      final draft = ProfileDraft.of(_account).copyWith(firstName: ' ', lastName: '', phone: '');
      expect(checkProfile(_account, draft, today: _today), {
        ProfileField.firstName: ProfileIssue.required,
        ProfileField.lastName: ProfileIssue.required,
        ProfileField.phone: ProfileIssue.required,
      });
    });

    test('an empty optional field of a new account is fine', () {
      const blank = Account(id: 'x');
      expect(checkProfile(blank, ProfileDraft.of(blank), today: _today), isEmpty);
    });

    test('a phone that is not international is refused', () {
      final draft = ProfileDraft.of(_account).copyWith(phone: '12345');
      expect(checkProfile(_account, draft, today: _today), {
        ProfileField.phone: ProfileIssue.invalid,
      });
    });

    test('a birth date must be a past calendar date', () {
      ProfileIssue? issue(String date) => checkProfile(
        _account,
        ProfileDraft.of(_account).copyWith(birthDate: date),
        today: _today,
      )[ProfileField.birthDate];
      expect(issue('2000-02-29'), isNull);
      expect(issue('2027-01-01'), ProfileIssue.invalid);
      expect(issue('1899-12-31'), ProfileIssue.invalid);
      expect(issue('2001-02-29'), ProfileIssue.invalid);
      expect(issue('31/12/1990'), ProfileIssue.invalid);
    });
  });

  group('patchApplied', () {
    test('true when every sent field reads back', () {
      const patch = AccountPatch(firstName: 'Anaïs', city: 'Blagnac');
      const after = Account(id: 'acc-1', firstName: 'Anaïs', lastName: 'Martin', city: 'Blagnac');
      expect(patchApplied(after, patch), isTrue);
    });

    test('false when a field kept its old value', () {
      const patch = AccountPatch(firstName: 'Anaïs');
      expect(patchApplied(_account, patch), isFalse);
    });

    test('compares the address by street and complement, empty as absent', () {
      const patch = AccountPatch(
        address: PostalAddress(name: '1 rue Alsace', complement: ''),
      );
      expect(patchApplied(_account, patch), isTrue);
    });
  });
}
