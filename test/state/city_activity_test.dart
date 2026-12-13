import 'dart:convert';

import 'package:biclou/core/error/failure.dart';
import 'package:biclou/core/kv_store.dart';
import 'package:biclou/core/pref_keys.dart';
import 'package:biclou/data/api/api_client.dart';
import 'package:biclou/data/api/client_token_store.dart';
import 'package:biclou/data/auth/auth_tokens.dart';
import 'package:biclou/data/auth/identity_store.dart';
import 'package:biclou/data/auth/keycloak_client.dart';
import 'package:biclou/domain/city_activity.dart';
import 'package:biclou/state/city.dart';
import 'package:biclou/state/city_activity.dart';
import 'package:biclou/state/services.dart';
import 'package:biclou/state/session.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_http.dart';
import '../support/fakes.dart';

/// Hands out a token named after the city it was asked for.
final class _CityIdentity implements IdentitySource {
  @override
  Future<String> accessToken(String contract, {bool forceRefresh = false}) async =>
      'identity-$contract';
}

/// Keycloak that never answers a refresh.
final class _Keycloak implements KeycloakClient {
  @override
  Future<void> logout(AuthTokens tokens) async {}

  @override
  Future<AuthTokens> refresh(AuthTokens current) async =>
      throw AppFailure(FailureKind.offline, code: 'test.offline');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

AuthTokens _session(String contract, String accountId) => AuthTokens(
  contract: contract,
  clientId: 'vls-web-$contract',
  accessToken: 'access-$contract',
  accessExpiresAt: DateTime.now().add(const Duration(hours: 1)),
  refreshToken: 'refresh-$contract',
  refreshExpiresAt: null,
  idToken: 'id-$contract',
  accountId: accountId,
);

void main() {
  late MemorySecretStore secrets;
  late FakeAdapter adapter;

  setUp(() {
    secrets = MemorySecretStore()
      ..values[IdentityStore.storageKey] = jsonEncode({
        'toulouse': _session('toulouse', 'acc-1').toJson(),
        'lyon': _session('lyon', 'acc-2').toJson(),
      });
    adapter = FakeAdapter(
      routes({
        'GET /contracts/toulouse/accounts/acc-1/trips/ongoing': (_) => FakeResponse.json([]),
        'GET /contracts/lyon/accounts/acc-2/trips/ongoing': (_) =>
            FakeResponse.json(readFixtureJson('account/trips_ongoing.json')),
      }),
    );
  });

  Future<ProviderContainer> container() async {
    final tokenDio = Dio()
      ..httpClientAdapter = FakeAdapter(
        (_) => FakeResponse.json({'accessToken': 'client-token', 'refreshToken': 'refresh'}),
      );
    final api = ApiClient(
      userAgent: 'biclou-test',
      clientTokens: ClientTokenStore(dio: tokenDio, load: () async => null, save: (_) async {}),
      identity: _CityIdentity(),
      dio: Dio()..httpClientAdapter = adapter,
    );
    final c = testContainer(
      overrides: [
        ...testOverrides(
          prefs: MemoryKeyValueStore({PrefKeys.city: 'toulouse'}),
          secrets: secrets,
          api: api,
        ),
        keycloakClientProvider.overrideWithValue(_Keycloak()),
      ],
    );
    addTearDown(c.dispose);
    c.listen(otherCityActivityProvider, (_, _) {});
    await c.read(identityStoreProvider).restore();
    await Future<void>.delayed(Duration.zero);
    return c;
  }

  test(
    "another city's ride shows from the city on screen, read with that city's identity",
    () async {
      final c = await container();

      await c.read(cityAccountActivityProvider('lyon').future);

      expect(c.read(otherCityActivityProvider), (contract: 'lyon', activity: CityActivity.ride));
      expect(adapter.requests, isNotEmpty);
      for (final asked in adapter.requests) {
        expect(asked.path, '/contracts/lyon/accounts/acc-2/trips/ongoing');
        expect(asked.header('Identity'), 'identity-lyon');
      }
    },
  );

  test('the city on screen is left to its own banner', () async {
    final c = await container();
    await c.read(cityAccountActivityProvider('lyon').future);
    await Future<void>.delayed(const Duration(milliseconds: 10));
    await c.read(cityChoiceProvider.notifier).choose('lyon');
    await Future<void>.delayed(Duration.zero);
    adapter.requests.clear();

    await c.read(cityAccountActivityProvider('toulouse').future);

    expect(c.read(otherCityActivityProvider), isNull, reason: 'Toulouse is idle');
    expect(adapter.requests, isNotEmpty);
    expect(adapter.requests.map((r) => r.header('Identity')), everyElement('identity-toulouse'));
  });

  test('a city without a session is not read', () async {
    final c = await container();
    await c.read(citySessionsProvider.notifier).signOut('lyon');

    expect(c.read(cityAccountApiProvider('lyon')), isNull);
    expect(await c.read(cityAccountActivityProvider('lyon').future), isNull);
    expect(c.read(otherCityActivityProvider), isNull);
  });
}
