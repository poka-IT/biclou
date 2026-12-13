import 'dart:async';

import 'package:clock/clock.dart';

import '../../core/error/failure.dart';
import '../../core/log/log.dart';
import '../api/api_client.dart';
import 'auth_tokens.dart';
import 'city_vault.dart';
import 'keycloak_client.dart';

export 'city_vault.dart' show SecretStore;

/// Logs in again without the user, after Keycloak refused the refresh
/// token of [expired] (whose `contract` says the city). Returns null when
/// it cannot (nothing stored), throws [LoginRefused] when Keycloak refuses,
/// or [AppFailure] when it could not reach it.
typedef Reauthenticate = Future<AuthTokens?> Function(AuthTokens expired);

/// Why the last session of a city ended, for the login screen to explain
/// it.
enum SessionEnd {
  /// The user signed out.
  signedOut,

  /// Keycloak refused the session and no silent login was possible.
  refused,

  /// The account was opened on another device (one-device policy).
  otherDevice,

  /// The stored code no longer works: changed elsewhere.
  credentialsChanged,

  /// The account is locked.
  locked,
}

/// Holds the signed-in sessions, one per city (contract), and hands out
/// valid access tokens for each.
///
/// Every city is independent: its own tokens, its own renewal, its own
/// end. A request names its city ([accessToken]), so it never carries the
/// token of another one, and a refusal in one city never touches another.
///
/// A session survives as long as Keycloak accepts it:
/// - renewal is single flight per city: concurrent requests that find the
///   token about to expire share one refresh, and the rotated refresh
///   token is saved before anyone gets the new access token;
/// - local expiry dates are hints, never a reason to sign out: the refresh
///   token is always offered to Keycloak;
/// - a network failure keeps the session, so a tunnel or a dead zone never
///   signs the user out;
/// - when Keycloak refuses the refresh token, [reauthenticate] logs in
///   again with the stored credentials of that city, unseen by the
///   screens. Only a refusal of that login ends the session, with its
///   reason in [lastEnd].
///
/// Persistence: one secure entry, [storageKey], with a record per city
/// ([CityVault]). The single-session entry of earlier versions,
/// [legacyKey], is moved into it at the first [restore].
class IdentityStore implements IdentitySource {
  IdentityStore({required this.keycloak, required SecretStore secrets, this.reauthenticate})
    : _vault = CityVault(secrets, key: storageKey, legacyKey: legacyKey);

  final KeycloakClient keycloak;
  final Reauthenticate? reauthenticate;
  final CityVault _vault;

  static const storageKey = 'sessions.v2';
  static const legacyKey = 'session.v1';

  /// [warmUp] renews a token that expires within this margin.
  static const warmUpMargin = Duration(minutes: 5);

  final _cities = <String, _City>{};

  /// Cities changed since launch: [restore] leaves them alone.
  final _touched = <String>{};
  Future<Map<String, AuthTokens>>? _restoring;
  bool _restored = false;
  final _changes = StreamController<Map<String, AuthTokens>>.broadcast();

  /// Whether [restore] has completed.
  bool get isRestored => _restored;

  /// The signed-in sessions by contract.
  Map<String, AuthTokens> get sessions =>
      Map.unmodifiable({for (final MapEntry(:key, :value) in _cities.entries) key: ?value.tokens});

  /// The session of [contract], or null.
  AuthTokens? current(String contract) => _cities[contract]?.tokens;

  /// Why the previous session of [contract] ended; null while none ended.
  SessionEnd? lastEnd(String contract) => _cities[contract]?.lastEnd;

  /// Emits every session on sign-in, sign-out and expiry, in any city (not
  /// on silent renewals).
  Stream<Map<String, AuthTokens>> get changes => _changes.stream;

  /// Reads the stored sessions, once. Never throws.
  Future<Map<String, AuthTokens>> restore() => _restoring ??= _restore();

  Future<Map<String, AuthTokens>> _restore() async {
    final stored = await _vault.load();
    for (final MapEntry(key: contract, value: json) in stored.entries) {
      if (_touched.contains(contract)) continue;
      final tokens = AuthTokens.fromJson(json);
      // No account id: a sign-in interrupted before the account was
      // resolved, never shown to the user.
      final usable =
          tokens.contract == contract &&
          tokens.accountId != null &&
          (tokens.refreshToken.isNotEmpty || tokens.accessValid);
      if (!usable) {
        log.i('auth', 'stored session unusable, dropped', tokens.describe());
        try {
          await _save(contract, null);
        } catch (e) {
          log.w('auth', 'unusable session not deleted', data: {'contract': contract}, error: e);
        }
        continue;
      }
      _city(contract).tokens = tokens;
      log.i('auth', 'session restored', tokens.describe());
    }
    _restored = true;
    return sessions;
  }

  /// Opens the session of `tokens.contract`, replacing only that city's.
  Future<void> signIn(AuthTokens tokens) async {
    final city = _city(tokens.contract);
    _touched.add(tokens.contract);
    city
      ..tokens = tokens
      ..lastEnd = null;
    await _save(tokens.contract, tokens);
    _announce();
  }

  /// Updates the stored session of `tokens.contract` without signalling a
  /// new sign-in.
  Future<void> update(AuthTokens tokens) async {
    _touched.add(tokens.contract);
    _city(tokens.contract).tokens = tokens;
    await _save(tokens.contract, tokens);
  }

  /// Ends the session of [contract]; the other cities keep theirs.
  Future<void> signOut(String contract, {bool remote = true}) async {
    final city = _city(contract);
    final tokens = city.tokens;
    _touched.add(contract);
    city
      ..tokens = null
      ..lastEnd = SessionEnd.signedOut;
    await _save(contract, null);
    _announce();
    log.i('auth', 'signed out', {'contract': contract, 'remote': remote});
    if (remote && tokens != null) unawaited(keycloak.logout(tokens));
  }

  /// Ends the session of every city, in one write.
  Future<void> signOutAll({bool remote = true}) async {
    final ended = <AuthTokens>[];
    for (final MapEntry(:key, value: city) in _cities.entries) {
      _touched.add(key);
      if (city.tokens case final t?) ended.add(t);
      city
        ..tokens = null
        ..lastEnd = SessionEnd.signedOut;
    }
    await _vault.clear();
    _announce();
    log.i('auth', 'signed out of every city', {'cities': ended.length, 'remote': remote});
    if (remote) {
      for (final t in ended) {
        unawaited(keycloak.logout(t));
      }
    }
  }

  @override
  Future<String> accessToken(String contract, {bool forceRefresh = false}) async {
    final city = _cities[contract];
    final tokens = city?.tokens;
    if (city == null || tokens == null) {
      throw AppFailure(FailureKind.sessionExpired, code: 'session.none', operation: 'identity');
    }
    if (!forceRefresh && tokens.accessValid) return tokens.accessToken;
    final renewed = await (city.refreshing ??= _refresh(
      city,
      tokens,
    ).whenComplete(() => city.refreshing = null));
    return renewed.accessToken;
  }

  /// Renews ahead of need, every city on its own: at launch and when the
  /// app comes back to the foreground, so a refusal is handled before the
  /// user taps "unlock", and Keycloak's idle timers restart. Never throws.
  Future<void> warmUp() =>
      Future.wait([for (final MapEntry(:key, :value) in _cities.entries) _warmUp(key, value)]);

  Future<void> _warmUp(String contract, _City city) async {
    final tokens = city.tokens;
    if (tokens == null) return;
    if (clock.now().isBefore(tokens.accessExpiresAt.subtract(warmUpMargin))) return;
    try {
      await accessToken(contract, forceRefresh: true);
    } on AppFailure catch (f) {
      log.w('auth', 'warm-up renewal failed', data: {'contract': contract, ...f.toLog()});
    }
  }

  Future<AuthTokens> _refresh(_City city, AuthTokens tokens) async {
    AuthTokens renewed;
    try {
      if (tokens.refreshToken.isEmpty) {
        throw AppFailure(
          FailureKind.sessionExpired,
          code: 'session.noRefreshToken',
          operation: 'identity',
        );
      }
      renewed = await keycloak.refresh(tokens);
      log.d('auth', 'access token renewed', {'contract': tokens.contract});
    } on AppFailure catch (f) {
      // Network failures keep the session; a refusal of another session
      // than the current one (signed out meanwhile) changes nothing.
      if (f.kind != FailureKind.sessionExpired || !city.holds(tokens)) rethrow;
      renewed = await _relogin(city, tokens, f);
    }
    // A sign-out, or a sign-out and a new sign-in, during the request wins.
    if (!city.holds(tokens)) {
      throw AppFailure(FailureKind.sessionExpired, code: 'session.none', operation: 'identity');
    }
    city.tokens = renewed;
    // The refresh token may be single use (docs/api.md §2.2): saved before
    // the new access token is handed out.
    await _save(tokens.contract, renewed);
    return renewed;
  }

  Future<AuthTokens> _relogin(_City city, AuthTokens tokens, AppFailure refusal) async {
    final again = reauthenticate;
    AuthTokens? fresh;
    if (again != null) {
      log.i('auth', 'refresh refused, silent login', {
        'contract': tokens.contract,
        'errorCode': refusal.code,
      });
      try {
        fresh = await again(tokens);
      } on LoginRefused catch (r) {
        if (city.holds(tokens)) {
          await _expire(
            city,
            tokens.contract,
            'silent login refused (${r.reason.name})',
            _endFor(r.reason),
          );
        }
        throw AppFailure(
          FailureKind.sessionExpired,
          code: 'session.relogin.${r.reason.name}',
          operation: 'identity',
          cause: r,
        );
      }
      // Any AppFailure (offline, timeout...) propagates: the session stays,
      // and the next request tries again.
    }
    if (fresh == null) {
      if (city.holds(tokens)) {
        await _expire(
          city,
          tokens.contract,
          'refresh refused (${refusal.code})',
          SessionEnd.refused,
        );
      }
      throw refusal;
    }
    if (fresh.contract != tokens.contract) {
      // Never install another city's session here.
      throw AppFailure(
        FailureKind.unexpected,
        code: 'session.reloginContract',
        operation: 'identity',
      );
    }
    log.i('auth', 'session renewed by a silent login', fresh.describe());
    // Same credentials, same account: keep what the session had resolved.
    return fresh.copyWith(email: tokens.email, accountId: tokens.accountId);
  }

  static SessionEnd _endFor(LoginRefusal reason) => switch (reason) {
    LoginRefusal.badCredentials => SessionEnd.credentialsChanged,
    LoginRefusal.otherDevice => SessionEnd.otherDevice,
    LoginRefusal.locked => SessionEnd.locked,
    LoginRefusal.needsBrowser => SessionEnd.refused,
  };

  Future<void> _expire(_City city, String contract, String why, SessionEnd end) async {
    log.w('auth', 'session ended: $why', data: {'contract': contract});
    city
      ..tokens = null
      ..lastEnd = end;
    await _save(contract, null);
    _announce();
  }

  _City _city(String contract) => _cities.putIfAbsent(contract, _City.new);

  Future<void> _save(String contract, AuthTokens? tokens) => _vault.put(contract, tokens?.toJson());

  void _announce() => _changes.add(sessions);
}

/// The session of one city.
final class _City {
  AuthTokens? tokens;
  Future<AuthTokens>? refreshing;
  SessionEnd? lastEnd;

  /// Whether [t] is still the session in place; [IdentityStore.update]
  /// keeps the same refresh token.
  bool holds(AuthTokens t) => tokens?.refreshToken == t.refreshToken;
}
