import 'package:biclou/data/contract/contract.dart';
import 'package:biclou/domain/account_login.dart';
import 'package:flutter_test/flutter_test.dart';

Contract _contract(String name, {Map<String, String> features = const {}}) => Contract.fromJson({
  'id': 1,
  'name': name,
  'url': 'https://example.org/',
  'features': [
    for (final e in features.entries)
      {
        'name': e.key,
        'active': true,
        'parameter': {'name': e.key, 'value': e.value},
      },
  ],
});

void main() {
  group('checkLoginId', () {
    test('accepts an e-mail address, spaces around included', () {
      expect(checkLoginId('ana@example.org'), isNull);
      expect(checkLoginId('  ana.b+velo@mail.example.fr '), isNull);
    });

    test('refuses an empty value', () {
      expect(checkLoginId(''), LoginIdIssue.empty);
      expect(checkLoginId('   '), LoginIdIssue.empty);
    });

    test('refuses a malformed address', () {
      expect(checkLoginId('ana@'), LoginIdIssue.invalid);
      expect(checkLoginId('ana@example'), LoginIdIssue.invalid);
      expect(checkLoginId('@example.org'), LoginIdIssue.invalid);
      expect(checkLoginId('ana @example.org'), LoginIdIssue.invalid);
      expect(checkLoginId('ana@@example.org'), LoginIdIssue.invalid);
    });

    test('accepts a Keycloak username without @ (docs/api.md §2.2)', () {
      expect(checkLoginId('jdupont42'), isNull);
    });

    test('refuses a username with spaces or too short', () {
      expect(checkLoginId('j d'), LoginIdIssue.invalid);
      expect(checkLoginId('jd'), LoginIdIssue.invalid);
    });
  });

  group('normalizeCode and checkCode', () {
    test('strips spaces', () {
      expect(normalizeCode(' 12 34 56 '), '123456');
    });

    test('accepts exactly six digits', () {
      expect(checkCode('123456'), isNull);
      expect(checkCode('123 456'), isNull);
    });

    test('refuses empty, short, long or non-digit codes', () {
      expect(checkCode(''), CodeIssue.empty);
      expect(checkCode('12345'), CodeIssue.notSixDigits);
      expect(checkCode('1234567'), CodeIssue.notSixDigits);
      expect(checkCode('12a456'), CodeIssue.notSixDigits);
    });
  });

  group('identityProviders', () {
    test('Toulouse offers Tisséo when external_idp.enabled is true', () {
      final providers = identityProviders(
        _contract('toulouse', features: {'external_idp.enabled': 'true'}),
      );
      expect(providers.single.alias, 'toulouse-tisseo');
      expect(providers.single.label, 'Tisséo');
    });

    test('Besançon offers Ginko', () {
      final providers = identityProviders(
        _contract('besancon', features: {'external_idp.enabled': 'true'}),
      );
      expect(providers.single.alias, 'besancon-ginko');
    });

    test('nothing without the feature', () {
      expect(identityProviders(_contract('toulouse')), isEmpty);
    });

    test('nothing for a contract whose alias is unknown', () {
      expect(
        identityProviders(_contract('lyon', features: {'external_idp.enabled': 'true'})),
        isEmpty,
      );
    });
  });

  group('webLoginPrompt', () {
    test('registration opens the form with prompt=create', () {
      expect(webLoginPrompt(WebLoginMode.register), 'create');
    });

    test('sign-in and reset start on the login page', () {
      expect(webLoginPrompt(WebLoginMode.signIn), isNull);
      expect(webLoginPrompt(WebLoginMode.resetCode), isNull);
    });
  });

  group('isScopeRefusal', () {
    test('recognises Keycloak refusing a scope on the redirect', () {
      expect(
        isScopeRefusal(Uri.parse('https://x/openid_connect_login?error=invalid_scope&state=s')),
        isTrue,
      );
      expect(isScopeRefusal(Uri.parse('https://x/openid_connect_login?code=c&state=s')), isFalse);
      expect(
        isScopeRefusal(Uri.parse('https://x/openid_connect_login?error=access_denied')),
        isFalse,
      );
    });
  });

  group('deviceIdScript', () {
    test('sets the device id on the device form only, as a JSON string', () {
      final js = deviceIdScript('ab"12');
      expect(js, contains('vls-form-device-id'));
      expect(js, contains(r'"ab\"12"'));
    });
  });
}
