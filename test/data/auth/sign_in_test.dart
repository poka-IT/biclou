import 'package:biclou/core/error/failure.dart';
import 'package:biclou/core/kv_store.dart';
import 'package:biclou/core/pref_keys.dart';
import 'package:biclou/data/api/api_client.dart';
import 'package:biclou/data/api/client_token_store.dart';
import 'package:biclou/data/auth/auth_tokens.dart';
import 'package:biclou/data/auth/identity_store.dart';
import 'package:biclou/data/auth/keycloak_client.dart';
import 'package:biclou/data/auth/sign_in.dart';
import 'package:biclou/data/contract/contract.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_http.dart';

final _toulouse = Contract.fromJson(const {
  'id': 1,
  'name': 'toulouse',
  'commercialName': 'vélôToulouse',
  'url': 'https://www.velo.toulouse.fr/',
});

AuthTokens _tokens({String? email = 'ana@example.org', String access = 'access-1'}) => AuthTokens(
  contract: 'toulouse',
  accessToken: access,
  accessExpiresAt: DateTime.now().add(const Duration(minutes: 5)),
  refreshToken: 'refresh',
  refreshExpiresAt: DateTime.now().add(const Duration(days: 30)),
  idToken: null,
  clientId: 'vls-web-toulouse',
  email: email,
);

final class _Keycloak implements KeycloakClient {
  final logins = <({String email, String code, String deviceId})>[];
  int logouts = 0;
  AuthTokens next = _tokens();
  Object? loginError;

  @override
  Future<AuthTokens> login({
    required Contract contract,
    required String email,
    required String code,
    required String deviceId,
  }) async {
    logins.add((email: email, code: code, deviceId: deviceId));
    if (loginError != null) throw loginError!;
    return next;
  }

  @override
  Future<AuthTokens> finish(AuthorizationRequest req, Uri redirect) async => next;

  @override
  Future<void> logout(AuthTokens tokens) async => logouts++;

  String? accountMail;
  int accountReads = 0;

  @override
  Future<String?> accountEmail(AuthTokens tokens) async {
    accountReads++;
    return accountMail;
  }

  @override
  Future<AuthTokens> refresh(AuthTokens current) async => current;

  @override
  AuthorizationRequest authorizationRequest(
    Contract contract, {
    String? idpHint,
    String? prompt,
    bool offline = true,
  }) => throw UnimplementedError();
}

final class _Secrets implements SecretStore {
  final values = <String, String>{};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String? value) async =>
      value == null ? values.remove(key) : values[key] = value;
}

final class _Harness {
  _Harness(Responder api) : adapter = FakeAdapter(api) {
    identity = IdentityStore(keycloak: keycloak, secrets: secrets);
    final client = ApiClient(
      userAgent: 'test',
      clientTokens: ClientTokenStore(
        dio: Dio()
          ..httpClientAdapter = FakeAdapter(
            (_) => FakeResponse.json({'accessToken': 'c', 'refreshToken': 'r'}),
          ),
        load: () async => null,
        save: (_) async {},
      ),
      identity: identity,
      dio: Dio()..httpClientAdapter = adapter,
      sleep: (_) async {},
    );
    service = SignInService(
      keycloak: keycloak,
      identity: identity,
      api: client,
      prefs: prefs,
      secrets: vault,
    );
  }

  final FakeAdapter adapter;
  final keycloak = _Keycloak();
  final secrets = _Secrets();

  /// Where the credentials for a silent login live (the same secure store
  /// in the app; apart here to tell them from the session).
  final vault = _Secrets();
  final prefs = MemoryKeyValueStore();
  late final IdentityStore identity;
  late final SignInService service;
}

void main() {
  const idPath = '/contracts/toulouse/accounts/ana%40example.org/id';

  test('signs in with a code, resolves the account and stores the session', () async {
    final h = _Harness(routes({'GET $idPath': (_) => FakeResponse.json('acc-42')}));
    final emitted = <AuthTokens?>[];
    final sub = h.identity.changes.listen(emitted.add);

    final t = await h.service.withCode(
      contract: _toulouse,
      email: ' ana@example.org ',
      code: '123456',
    );

    expect(t.accountId, 'acc-42');
    expect(t.email, 'ana@example.org');
    expect(h.identity.current?.accountId, 'acc-42');
    expect(h.keycloak.logins.single.email, 'ana@example.org');
    expect(h.keycloak.logins.single.code, '123456');
    expect(
      h.adapter.last.header('Identity'),
      'access-1',
      reason: 'the id route needs the identity',
    );
    expect(h.prefs.getString(PrefKeys.lastEmail), 'ana@example.org');
    expect(h.secrets.values, isNotEmpty, reason: 'the session survives a restart');
    await pumpEventQueue();
    expect(emitted.single?.accountId, 'acc-42');
    await sub.cancel();
  });

  test('keeps one device id per installation', () async {
    final h = _Harness(routes({'GET $idPath': (_) => FakeResponse.json('acc-42')}));
    await h.service.withCode(contract: _toulouse, email: 'ana@example.org', code: '1');
    await h.service.withCode(contract: _toulouse, email: 'ana@example.org', code: '2');
    final ids = h.keycloak.logins.map((l) => l.deviceId).toSet();
    expect(ids, hasLength(1));
    expect(ids.single, matches(RegExp(r'^[0-9a-f]{16}$')));
    expect(h.prefs.getString(PrefKeys.deviceId), ids.single);
  });

  test('reuses a stored device id', () async {
    final h = _Harness(routes({'GET $idPath': (_) => FakeResponse.json('acc-42')}));
    await h.prefs.setString(PrefKeys.deviceId, '0123456789abcdef');
    await h.service.withCode(contract: _toulouse, email: 'ana@example.org', code: '1');
    expect(h.keycloak.logins.single.deviceId, '0123456789abcdef');
  });

  test('a refused login leaves no session and no remembered e-mail', () async {
    final h = _Harness(routes({}));
    h.keycloak.loginError = const LoginRefused(LoginRefusal.badCredentials);
    await expectLater(
      h.service.withCode(contract: _toulouse, email: 'ana@example.org', code: 'bad'),
      throwsA(isA<LoginRefused>()),
    );
    expect(h.identity.current, isNull);
    expect(h.prefs.getString(PrefKeys.lastEmail), isNull);
  });

  test('when the account cannot be resolved, the half-open session is dropped locally', () async {
    final h = _Harness(routes({'GET $idPath': (_) => const FakeResponse(503, '')}));
    await expectLater(
      h.service.withCode(contract: _toulouse, email: 'ana@example.org', code: '1'),
      throwsA(isA<AppFailure>().having((f) => f.kind, 'kind', FailureKind.serviceDown)),
    );
    expect(h.identity.current, isNull);
    expect(h.secrets.values, isEmpty);
    expect(h.keycloak.logouts, 0, reason: 'no remote logout for a session never shown');
  });

  test('completes a web login with the e-mail of the token', () async {
    final h = _Harness(routes({'GET $idPath': (_) => FakeResponse.json('acc-7')}));
    final t = await h.service.completeWeb(
      _request,
      Uri.parse('https://www.velo.toulouse.fr/openid_connect_login?code=c&state=s'),
    );
    expect(t.accountId, 'acc-7');
    expect(h.identity.current?.email, 'ana@example.org');
  });

  test('a token without e-mail: the address comes from the Keycloak account', () async {
    final h = _Harness(routes({'GET $idPath': (_) => FakeResponse.json('acc-8')}));
    h.keycloak.next = _tokens(email: null);
    h.keycloak.accountMail = 'ana@example.org';
    final t = await h.service.completeWeb(_request, Uri.parse('https://x/?code=c'));
    expect(t.accountId, 'acc-8');
    expect(h.identity.current?.email, 'ana@example.org');
    expect(h.keycloak.accountReads, 1);
  });

  test('a code login with a username: the address comes from the Keycloak account', () async {
    final h = _Harness(routes({'GET $idPath': (_) => FakeResponse.json('acc-9')}));
    h.keycloak.next = _tokens(email: null);
    h.keycloak.accountMail = 'ana@example.org';
    final t = await h.service.withCode(contract: _toulouse, email: 'jdupont', code: '1');
    expect(t.accountId, 'acc-9', reason: 'the account is resolved by address, never by username');
    expect(h.identity.current?.email, 'ana@example.org');
    expect(h.service.lastEmail, 'jdupont', reason: 'the form shows what the user typed');
  });

  test('a token with an e-mail does not ask the Keycloak account', () async {
    final h = _Harness(routes({'GET $idPath': (_) => FakeResponse.json('acc-7')}));
    await h.service.completeWeb(_request, Uri.parse('https://x/?code=c'));
    expect(h.keycloak.accountReads, 0);
  });

  test('no e-mail in the token nor in the account: cannot be completed', () async {
    final h = _Harness(routes({}));
    h.keycloak.next = _tokens(email: null);
    await expectLater(
      h.service.completeWeb(_request, Uri.parse('https://x/?code=c')),
      throwsA(isA<AppFailure>().having((f) => f.code, 'code', 'session.noEmail')),
    );
    expect(h.identity.current, isNull);
  });

  test('signs out remotely', () async {
    final h = _Harness(routes({'GET $idPath': (_) => FakeResponse.json('acc-42')}));
    await h.service.withCode(contract: _toulouse, email: 'ana@example.org', code: '1');
    await h.service.signOut();
    await pumpEventQueue();
    expect(h.identity.current, isNull);
    expect(h.keycloak.logouts, 1);
  });

  group('silent login', () {
    Future<_Harness> signedIn() async {
      final h = _Harness(routes({'GET $idPath': (_) => FakeResponse.json('acc-42')}));
      await h.service.withCode(contract: _toulouse, email: 'ana@example.org', code: '123456');
      h.keycloak.logins.clear();
      return h;
    }

    test('a code login keeps the credentials in the secure store', () async {
      final h = await signedIn();
      expect(h.vault.values, isNotEmpty);
      expect(h.vault.values.values.single, contains('123456'));
    });

    test('logs in again with the stored e-mail, code and device id', () async {
      final h = await signedIn();
      final device = h.prefs.getString(PrefKeys.deviceId);
      h.keycloak.next = _tokens(access: 'access-2');

      final t = await h.service.silentSignIn(h.identity.current!);

      expect(t!.accessToken, 'access-2');
      final login = h.keycloak.logins.single;
      expect((login.email, login.code, login.deviceId), ('ana@example.org', '123456', device));
      expect(
        h.adapter.requests.where((r) => r.path.endsWith('/id')),
        hasLength(1),
        reason: 'only the first login resolves the account: the API would wait on the identity being renewed',
      );
    });

    test('a username without @: logs in again with it, the session keeps the address', () async {
      final h = _Harness(routes({'GET $idPath': (_) => FakeResponse.json('acc-42')}));
      h.keycloak.next = _tokens(email: null);
      h.keycloak.accountMail = 'ana@example.org';
      await h.service.withCode(contract: _toulouse, email: 'jdupont', code: '123456');
      expect(h.identity.current?.email, 'ana@example.org');
      h.keycloak.logins.clear();

      h.keycloak.next = _tokens(email: null, access: 'access-2');
      final t = await h.service.silentSignIn(h.identity.current!);

      expect(t?.accessToken, 'access-2');
      expect(t?.email, 'ana@example.org');
      expect(h.keycloak.logins.single.email, 'jdupont');
    });

    test('nothing stored: null', () async {
      final h = _Harness(routes({}));
      expect(await h.service.silentSignIn(_tokens()), isNull);
      expect(h.keycloak.logins, isEmpty);
    });

    test('credentials of another account or city are not used', () async {
      final h = await signedIn();
      expect(await h.service.silentSignIn(_tokens(email: 'bob@example.org')), isNull);
      final lyon = AuthTokens.fromJson({..._tokens().toJson(), 'contract': 'lyon'});
      expect(await h.service.silentSignIn(lyon), isNull);
      expect(h.keycloak.logins, isEmpty);
    });

    test('a code refused by Keycloak is forgotten, the refusal goes up', () async {
      final h = await signedIn();
      h.keycloak.loginError = const LoginRefused(LoginRefusal.badCredentials);
      await expectLater(h.service.silentSignIn(h.identity.current!), throwsA(isA<LoginRefused>()));
      expect(h.vault.values, isEmpty);
    });

    test('another refusal keeps the credentials for a later try', () async {
      final h = await signedIn();
      h.keycloak.loginError = const LoginRefused(LoginRefusal.otherDevice);
      await expectLater(h.service.silentSignIn(h.identity.current!), throwsA(isA<LoginRefused>()));
      expect(h.vault.values, isNotEmpty);
    });

    test('sign-out forgets the credentials', () async {
      final h = await signedIn();
      await h.service.signOut();
      expect(h.vault.values, isEmpty);
    });

    test('a web login forgets credentials of a previous code login', () async {
      final h = await signedIn();
      await h.service.completeWeb(
        _request,
        Uri.parse('https://www.velo.toulouse.fr/openid_connect_login?code=c&state=s'),
      );
      expect(h.vault.values, isEmpty);
    });
  });

  test('offers the last e-mail for the next login', () async {
    final h = _Harness(routes({}));
    expect(h.service.lastEmail, isNull);
    await h.prefs.setString(PrefKeys.lastEmail, 'ana@example.org');
    expect(h.service.lastEmail, 'ana@example.org');
  });
}

final _request = AuthorizationRequest(
  url: Uri.parse('https://iam.cyclocity.fr/realms/vls-default/protocol/openid-connect/auth'),
  state: 's',
  nonce: 'n',
  verifier: 'v',
  redirectUri: 'https://www.velo.toulouse.fr/openid_connect_login',
  clientId: 'vls-web-toulouse',
  contract: 'toulouse',
);

/// Lets pending microtasks and stream events run.
Future<void> pumpEventQueue() => Future<void>.delayed(Duration.zero);
