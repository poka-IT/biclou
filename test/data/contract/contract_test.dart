import 'package:biclou/core/json.dart';
import 'package:biclou/data/contract/contract.dart';
import 'package:biclou/data/stations/stations_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

import '../../support/fake_http.dart';

Json _toulouseJson() =>
    (readFixtureJson('contract/contract_toulouse.json')! as Map).cast<String, Object?>();

Contract _toulouse() => Contract.fromJson(_toulouseJson());

Contract _withFeatures(List<Json> features) =>
    Contract.fromJson({..._toulouseJson(), 'features': features});

Json _feature(String name, String? value, {bool active = true, String? defaultValue}) => {
  'active': active,
  'name': name,
  'parameter': {'name': name, 'defaultValue': ?defaultValue, 'value': ?value},
};

void main() {
  group('Contract.fromJson on the Toulouse capture', () {
    test('reads identity, brand, locale and links', () {
      final c = _toulouse();
      expect(c.id, 10001);
      expect(c.name, 'toulouse');
      expect(c.commercialName, 'vélôToulouse');
      expect(c.displayName, 'vélôToulouse');
      expect(c.cityName, 'Toulouse');
      expect(c.currency, 'EUR');
      expect(c.timezone, 'Europe/Paris');
      expect(c.languages, ['fr', 'en', 'es']);
      expect(c.inMaintenance, isFalse);
      expect(c.url, 'https://velotoulouse.tisseo.fr/');
      expect(c.loginRedirectUri, 'https://velotoulouse.tisseo.fr/openid_connect_login');
      expect(c.logoutRedirectUri, 'https://velotoulouse.tisseo.fr/openid_connect_logout');
    });

    test('reads the centre from string coordinates', () {
      expect(_toulouse().center, const LatLng(43.604652, 1.444209));
    });

    test('keeps active features only, by their value', () {
      final c = _toulouse();
      expect(c.features.containsKey('geolocation.check.disabled'), isFalse);
      expect(c.features.containsKey('availabilities.based.on.opendata'), isFalse);
      expect(c.feature('bike.booking.duration'), '900');
      expect(c.feature('default.short.term.offer.id'), '1100801');
      expect(c.feature('missing'), isNull);
    });

    test('feature getters', () {
      final c = _toulouse();
      expect(c.bookingDuration, const Duration(minutes: 15));
      expect(c.releaseDistance, 200);
      expect(c.geolocationCheckDisabled, isFalse);
      expect(c.defaultShortTermOfferId, 1100801);
      expect(c.supportPhone, '0800 112 205');
      expect(c.supportMail, 'velotoulouse@contact.jcdecaux.com');
      expect(c.newsEnabled, isTrue);
      expect(c.qrScanEnabled, isTrue);
      expect(c.batteryLowElectric, 10);
      expect(c.batteryHighElectric, 60);
      expect(c.rewardsMaxCredit, 150);
      expect(c.featureBool('keycloak.enabled'), isTrue);
      expect(c.featureInt('crc.phone'), isNull);
    });

    test('Toulouse is public and supports accounts', () {
      expect(_toulouse().isPublic, isTrue);
      expect(_toulouse().supportsAccounts, isTrue);
    });
  });

  group('features', () {
    test('falls back on the default value when there is no value', () {
      final c = _withFeatures([_feature('bike.release.distance', null, defaultValue: '150')]);
      expect(c.releaseDistance, 150);
    });

    test('an inactive feature is absent, so its getter takes the app default', () {
      final c = _withFeatures([_feature('bike.booking.duration', '600', active: false)]);
      expect(c.bookingDuration, const Duration(seconds: 900));
      expect(c.releaseDistance, 200);
      expect(c.batteryLowElectric, 10);
      expect(c.batteryHighElectric, 60);
      expect(c.defaultShortTermOfferId, isNull);
      expect(c.newsEnabled, isFalse);
    });

    test('a feature without name or parameter is skipped', () {
      final c = _withFeatures([
        {
          'active': true,
          'parameter': {'value': 'x'},
        },
        {'active': true, 'name': 'no.parameter'},
      ]);
      expect(c.features, isEmpty);
    });

    test('featureBool is true only for "true", in any case', () {
      final c = _withFeatures([_feature('a', 'TRUE'), _feature('b', 'false'), _feature('c', '1')]);
      expect(c.featureBool('a'), isTrue);
      expect(c.featureBool('b'), isFalse);
      expect(c.featureBool('c'), isFalse);
      expect(c.featureBool('missing'), isFalse);
    });

    test('geolocation.check.disabled when active and true', () {
      expect(
        _withFeatures([_feature('geolocation.check.disabled', 'true')]).geolocationCheckDisabled,
        isTrue,
      );
    });

    test('accounts follow keycloak.enabled, whatever the contract name', () {
      expect(_withFeatures([]).supportsAccounts, isFalse);
      expect(_withFeatures([_feature('keycloak.enabled', 'false')]).supportsAccounts, isFalse);
      expect(
        _withFeatures([_feature('keycloak.enabled', 'true', active: false)]).supportsAccounts,
        isFalse,
      );
      expect(_withFeatures([_feature('keycloak.enabled', 'true')]).supportsAccounts, isTrue);
    });
  });

  group('contracts list', () {
    List<Contract> all() =>
        parseContracts(readFixtureJson('contract/contracts.json')! as List<Object?>);

    test('mulhouse has no account client, jcdecauxbike is not public', () {
      final byName = {for (final c in all()) c.name: c};
      expect(byName['mulhouse']!.supportsAccounts, isFalse);
      expect(byName['mulhouse']!.isPublic, isTrue);
      expect(byName['jcdecauxbike']!.isPublic, isFalse);
      expect(byName['lyon']!.supportsAccounts, isTrue);
      expect(byName['lyon']!.isPublic, isTrue);
    });

    test('Toyama: yen, Japanese first, its own centre', () {
      final c = all().firstWhere((c) => c.name == 'toyama');
      expect(c.currency, 'JPY');
      expect(c.timezone, 'Japan');
      expect(c.languages, ['en', 'ja']);
      expect(c.center!.latitude, closeTo(36.7024, 1e-4));
      expect(c.cityName, 'Toyama');
    });
  });

  group('defaults and names', () {
    test('a nearly empty contract', () {
      final c = Contract.fromJson(const {'name': 'besancon'});
      expect(c.id, 0);
      expect(c.commercialName, 'besancon');
      expect(c.currency, 'EUR');
      expect(c.timezone, 'Europe/Paris');
      expect(c.languages, ['fr']);
      expect(c.center, isNull);
      expect(c.cityName, 'Besançon');
      expect(c.features, isEmpty);
    });

    test('falls back on language when there is no contractLanguages', () {
      expect(Contract.fromJson(const {'name': 'x', 'language': 'sl'}).languages, ['sl']);
    });

    test('a URL without a trailing slash still gives the redirect URIs', () {
      final c = Contract.fromJson(const {'name': 'x', 'url': 'https://example.org'});
      expect(c.loginRedirectUri, 'https://example.org/openid_connect_login');
    });

    test('displayName falls back on the name', () {
      expect(Contract.fromJson(const {'name': 'lund', 'commercialName': ''}).displayName, 'lund');
    });

    test('equality by id and name', () {
      expect(_toulouse(), Contract.fromJson(const {'id': 10001, 'name': 'toulouse'}));
      expect(_toulouse(), isNot(Contract.fromJson(const {'id': 1, 'name': 'toulouse'})));
    });
  });
}
