import 'dart:convert';

import 'package:biclou/core/error/failure.dart';
import 'package:biclou/core/kv_store.dart';
import 'package:biclou/core/pref_keys.dart';
import 'package:biclou/data/auth/auth_tokens.dart';
import 'package:biclou/data/auth/identity_store.dart';
import 'package:biclou/data/auth/keycloak_client.dart';
import 'package:biclou/state/account.dart';
import 'package:biclou/state/city.dart';
import 'package:biclou/state/services.dart';
import 'package:biclou/state/session.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';

/// Keycloak that records sign-outs and never answers a refresh.
final class _Keycloak implements KeycloakClient {
  final logouts = <String>[];

  @override
  Future<void> logout(AuthTokens tokens) async => logouts.add(tokens.contract);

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
  late _Keycloak keycloak;

  setUp(() {
    secrets = MemorySecretStore();
    keycloak = _Keycloak();
  });

  void stored(List<AuthTokens> sessions) => secrets.values[IdentityStore.storageKey] = jsonEncode({
    for (final s in sessions) s.contract: s.toJson(),
  });

  /// A container showing [city], its sessions restored.
  Future<ProviderContainer> container({String city = 'toulouse'}) async {
    final c = testContainer(
      overrides: [
        ...testOverrides(prefs: MemoryKeyValueStore({PrefKeys.city: city}), secrets: secrets),
        keycloakClientProvider.overrideWithValue(keycloak),
      ],
    );
    addTearDown(c.dispose);
    c.listen(accountKeyProvider, (_, _) {});
    await c.read(identityStoreProvider).restore();
    await Future<void>.delayed(Duration.zero);
    return c;
  }

  test('unknown while the stored sessions are read', () {
    final c = testContainer(
      overrides: [
        ...testOverrides(secrets: secrets),
        keycloakClientProvider.overrideWithValue(keycloak),
      ],
    );
    addTearDown(c.dispose);
    expect(c.read(sessionControllerProvider), isA<SessionUnknown>());
    expect(c.read(citySessionsProvider).known, isFalse);
  });

  group('migration', () {
    test('the Toulouse session of the previous version stays signed in', () async {
      secrets.values[IdentityStore.legacyKey] = jsonEncode(_session('toulouse', 'acc-1').toJson());

      final c = await container();

      expect(
        c.read(sessionControllerProvider),
        const SignedIn(contract: 'toulouse', accountId: 'acc-1'),
      );
      expect(c.read(accountKeyProvider), (contract: 'toulouse', accountId: 'acc-1'));
      expect(secrets.values.keys, [IdentityStore.storageKey]);
    });
  });

  group('switching city', () {
    test('switches the account at once, with no new login', () async {
      stored([_session('toulouse', 'acc-1'), _session('lyon', 'acc-2')]);
      final c = await container();
      final keys = <({String contract, String accountId})?>[];
      c.listen(accountKeyProvider, (_, next) => keys.add(next));
      expect(c.read(accountApiProvider)?.contract, 'toulouse');

      await c.read(cityChoiceProvider.notifier).choose('lyon');

      expect(
        c.read(sessionControllerProvider),
        const SignedIn(contract: 'lyon', accountId: 'acc-2'),
      );
      await Future<void>.delayed(Duration.zero);
      expect(keys, [(contract: 'lyon', accountId: 'acc-2')]);
      expect(c.read(accountApiProvider)?.contract, 'lyon');
      expect(c.read(accountApiProvider)?.accountId, 'acc-2');
      expect(keycloak.logouts, isEmpty);
    });

    test('a city without a session is signed out; the others keep theirs', () async {
      stored([_session('toulouse', 'acc-1'), _session('lyon', 'acc-2')]);
      final c = await container();

      await c.read(cityChoiceProvider.notifier).choose('nantes');

      expect(c.read(sessionControllerProvider), isA<SignedOut>());
      expect(c.read(accountKeyProvider), isNull);
      expect(c.read(accountApiProvider), isNull);
      expect(c.read(citySessionsProvider).byContract.keys, unorderedEquals(['toulouse', 'lyon']));

      await c.read(cityChoiceProvider.notifier).choose('toulouse');
      expect(c.read(accountKeyProvider), (contract: 'toulouse', accountId: 'acc-1'));
    });

    test('lists the other signed-in cities', () async {
      stored([_session('toulouse', 'acc-1'), _session('lyon', 'acc-2'), _session('nantes', 'a3')]);
      final c = await container();
      expect(
        c.read(citySessionsProvider).others('toulouse').map((s) => s.contract),
        unorderedEquals(['lyon', 'nantes']),
      );
      expect(c.read(citySessionsProvider).others('dublin'), hasLength(3));
    });
  });

  group('sign-out', () {
    test('signing out of the city on screen keeps the others', () async {
      stored([_session('toulouse', 'acc-1'), _session('lyon', 'acc-2')]);
      final c = await container();

      await c.read(sessionControllerProvider.notifier).signOut();

      expect(c.read(sessionControllerProvider), isA<SignedOut>());
      expect(keycloak.logouts, ['toulouse']);
      final left = jsonDecode(secrets.values[IdentityStore.storageKey]!) as Map;
      expect(left.keys, ['lyon']);
      await c.read(cityChoiceProvider.notifier).choose('lyon');
      expect(c.read(accountKeyProvider), (contract: 'lyon', accountId: 'acc-2'));
    });

    test('signing out of another city leaves the one on screen untouched', () async {
      stored([_session('toulouse', 'acc-1'), _session('lyon', 'acc-2')]);
      final c = await container();
      final keys = <Object?>[];
      c.listen(accountKeyProvider, (_, next) => keys.add(next));

      await c.read(citySessionsProvider.notifier).signOut('lyon');

      expect(keys, isEmpty, reason: 'no account-scoped provider rebuilds');
      expect(c.read(accountKeyProvider), (contract: 'toulouse', accountId: 'acc-1'));
      expect(c.read(citySessionsProvider).byContract.keys, ['toulouse']);
    });

    test('a session that ends in another city leaves the one on screen untouched', () async {
      stored([_session('toulouse', 'acc-1'), _session('lyon', 'acc-2')]);
      final c = await container();
      final keys = <Object?>[];
      c.listen(accountKeyProvider, (_, next) => keys.add(next));

      await c.read(identityStoreProvider).signOut('lyon', remote: false);
      await Future<void>.delayed(Duration.zero);

      expect(keys, isEmpty);
      expect(c.read(citySessionsProvider).byContract.keys, ['toulouse']);
    });

    test('signing out of every city', () async {
      stored([_session('toulouse', 'acc-1'), _session('lyon', 'acc-2')]);
      final c = await container();

      await c.read(citySessionsProvider.notifier).signOutAll();

      expect(c.read(sessionControllerProvider), isA<SignedOut>());
      expect(c.read(citySessionsProvider).byContract, isEmpty);
      expect(keycloak.logouts, unorderedEquals(['toulouse', 'lyon']));
      expect(secrets.values, isEmpty);
    });
  });
}
