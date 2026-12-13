import 'dart:math' as math;

import '../../core/error/failure.dart';
import '../../core/json.dart';
import '../../core/kv_store.dart';
import '../../core/log/log.dart';
import '../../core/pref_keys.dart';
import '../account/account_api.dart';
import '../api/api_client.dart';
import '../contract/contract.dart';
import 'auth_tokens.dart';
import 'city_vault.dart';
import 'identity_store.dart';
import 'keycloak_client.dart';

/// Opens and closes the user's sessions, one per city: Keycloak login
/// (headless or web view), resolution of the account id the API routes
/// need, persistence. Signing in to a city never touches another city's
/// session.
///
/// A session becomes visible ([IdentityStore.signIn]) only once the
/// account id is known, so no screen ever sees a half-open session.
///
/// A code login keeps the e-mail and code of its city in [secrets] (the
/// platform's secure storage), so that [silentSignIn] can open a new
/// session when Keycloak ends the current one, without asking the user.
/// Signing out of a city forgets its code.
class SignInService {
  SignInService({
    required this.keycloak,
    required this.identity,
    required this.api,
    required this.prefs,
    required SecretStore secrets,
    math.Random? random,
  }) : _random = random ?? math.Random.secure(),
       _credentials = CityVault(secrets, key: credentialsKey, legacyKey: legacyCredentialsKey);

  final KeycloakClient keycloak;
  final IdentityStore identity;
  final ApiClient api;
  final KeyValueStore prefs;
  final math.Random _random;
  final CityVault _credentials;

  /// One record per city: `{contract, url, login, email, code}`.
  static const credentialsKey = 'auth.credentials.v2';

  /// The single record of earlier versions, moved at first use.
  static const legacyCredentialsKey = 'auth.credentials.v1';

  /// The e-mail of the last successful login, to prefill the form.
  String? get lastEmail => prefs.getString(PrefKeys.lastEmail);

  /// Headless login with e-mail and code (see [KeycloakClient.login]).
  /// Throws [LoginRefused] or [AppFailure].
  Future<AuthTokens> withCode({
    required Contract contract,
    required String email,
    required String code,
  }) async {
    // What the user typed: an address, or a Keycloak username without `@`
    // that only Keycloak accepts (docs/api.md §2.3).
    final login = email.trim();
    final tokens = await keycloak.login(
      contract: contract,
      email: login,
      code: code,
      deviceId: deviceId(),
    );
    final session = await _complete(tokens, email: login.contains('@') ? login : null);
    await prefs.setString(PrefKeys.lastEmail, login);
    await _saveCredentials(contract, login: login, email: session.email!, code: code.trim());
    return session;
  }

  /// Ends a web-view login once it reached the redirect URI. A web login
  /// cannot be replayed: credentials of an earlier code login in the same
  /// city go.
  Future<AuthTokens> completeWeb(AuthorizationRequest request, Uri redirect) async {
    final tokens = await keycloak.finish(request, redirect);
    final session = await _complete(tokens);
    await _credentials.put(session.contract, null);
    return session;
  }

  /// Ends the session of [contract] and forgets its code.
  Future<void> signOut(String contract) async {
    await _credentials.put(contract, null);
    await identity.signOut(contract);
  }

  /// Ends the session of every city and forgets every code.
  Future<void> signOutAll() async {
    await _credentials.clear();
    await identity.signOutAll();
  }

  /// A new Keycloak session for the account of [expired], in its city,
  /// with the e-mail and code stored for that city and the device id:
  /// [IdentityStore] calls it when Keycloak refuses the refresh token. Null
  /// when nothing usable is stored.
  ///
  /// The account id is not resolved again: the API would wait on the very
  /// identity being renewed, and the same e-mail is the same account.
  /// A refused code is forgotten; other refusals (another device, a locked
  /// account) keep it for a later try.
  Future<AuthTokens?> silentSignIn(AuthTokens expired) async {
    final c = await _readCredentials(expired.contract);
    if (c == null || c.contract.name != expired.contract) return null;
    if (expired.email != null && expired.email != c.email) return null;
    try {
      final tokens = await keycloak.login(
        contract: c.contract,
        email: c.login,
        code: c.code,
        deviceId: deviceId(),
      );
      log.i('auth', 'silent login succeeded', {'contract': expired.contract});
      return tokens.copyWith(email: c.email, accountId: expired.accountId);
    } on LoginRefused catch (r) {
      log.w(
        'auth',
        'silent login refused',
        data: {'contract': expired.contract, 'reason': r.reason.name},
      );
      if (r.reason == LoginRefusal.badCredentials) await _credentials.put(expired.contract, null);
      rethrow;
    }
  }

  /// [login] is what the form sent to Keycloak, [email] the account's
  /// address, which tells whether a session is the same account.
  Future<void> _saveCredentials(
    Contract contract, {
    required String login,
    required String email,
    required String code,
  }) => _credentials.put(contract.name, {
    'contract': contract.name,
    'url': contract.url,
    'login': login,
    'email': email,
    'code': code,
  });

  Future<({Contract contract, String login, String email, String code})?> _readCredentials(
    String contract,
  ) async {
    try {
      final json = await _credentials.read(contract);
      if (json == null) return null;
      final (name, url, email, code) = (
        json.str('contract'),
        json.str('url'),
        json.str('email'),
        json.str('code'),
      );
      if (name == null || url == null || email == null || code == null) return null;
      // The login needs only the contract's name and site (client id and
      // redirect URI). Credentials saved before `login` existed held an
      // address in `email`.
      return (
        contract: Contract.fromJson({'name': name, 'url': url}),
        login: json.str('login') ?? email,
        email: email,
        code: code,
      );
    } catch (e) {
      log.w('auth', 'stored credentials unreadable, dropped', error: e);
      await _credentials.put(contract, null);
      return null;
    }
  }

  /// The device id the login form binds the account to (one-device policy
  /// of the platform). Stable for the installation.
  String deviceId() {
    final existing = prefs.getString(PrefKeys.deviceId);
    if (existing != null && existing.isNotEmpty) return existing;
    final id = List.generate(16, (_) => _random.nextInt(16).toRadixString(16)).join();
    // Written before use: a crash right after login keeps the same id.
    prefs.setString(PrefKeys.deviceId, id).ignore();
    log.i('auth', 'device id created');
    return id;
  }

  Future<AuthTokens> _complete(AuthTokens tokens, {String? email}) async {
    // The account routes need the identity: install it in its city,
    // unannounced. The other cities keep theirs.
    await identity.update(tokens);
    try {
      // A username without `@` (identity providers): the address of the
      // Keycloak account (docs/api.md §2.3).
      final mail = tokens.email ?? email ?? await keycloak.accountEmail(tokens);
      if (mail == null || mail.isEmpty) {
        throw AppFailure(FailureKind.badResponse, code: 'session.noEmail', operation: 'accountId');
      }
      final id = await AccountApi.resolveAccountId(api, tokens.contract, mail);
      final session = tokens.copyWith(email: mail, accountId: id);
      await identity.signIn(session);
      log.i('auth', 'signed in', session.describe());
      return session;
    } catch (_) {
      await identity.signOut(tokens.contract, remote: false);
      rethrow;
    }
  }
}
