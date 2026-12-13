import 'dart:async';
import 'dart:convert';

import 'package:clock/clock.dart';

import '../../core/error/failure.dart';
import '../../core/log/log.dart';
import '../api/api_client.dart';
import 'auth_tokens.dart';
import 'keycloak_client.dart';

/// Secure persistence hooks (flutter_secure_storage in the app, a map in
/// tests).
abstract interface class SecretStore {
  Future<String?> read(String key);
  Future<void> write(String key, String? value);
}

/// Logs in again without the user, after Keycloak refused the refresh
/// token of [expired]. Returns null when it cannot (nothing stored), throws
/// [LoginRefused] when Keycloak refuses, or [AppFailure] when it could not
/// reach it.
typedef Reauthenticate = Future<AuthTokens?> Function(AuthTokens expired);

/// Why the last session ended, for the login screen to explain it.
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

/// Holds the signed-in session and hands out valid access tokens.
///
/// The session survives as long as Keycloak accepts it:
/// - renewal is single flight: concurrent requests that find the token
///   about to expire share one refresh;
/// - local expiry dates are hints, never a reason to sign out: the refresh
///   token is always offered to Keycloak;
/// - a network failure keeps the session, so a tunnel or a dead zone never
///   signs the user out;
/// - when Keycloak refuses the refresh token, [reauthenticate] logs in
///   again with the stored credentials, unseen by the screens. Only a
///   refusal of that login ends the session, with its reason in [lastEnd].
class IdentityStore implements IdentitySource {
  IdentityStore({required this.keycloak, required this.secrets, this.reauthenticate});

  final KeycloakClient keycloak;
  final SecretStore secrets;
  final Reauthenticate? reauthenticate;

  static const _key = 'session.v1';

  /// [warmUp] renews a token that expires within this margin.
  static const warmUpMargin = Duration(minutes: 5);

  AuthTokens? _tokens;
  Future<AuthTokens>? _refreshing;
  SessionEnd? _lastEnd;
  final _changes = StreamController<AuthTokens?>.broadcast();

  AuthTokens? get current => _tokens;

  /// Why the previous session ended; null while none ended.
  SessionEnd? get lastEnd => _lastEnd;

  /// Emits on sign-in, sign-out and expiry (not on silent renewals).
  Stream<AuthTokens?> get changes => _changes.stream;

  Future<AuthTokens?> restore() async {
    try {
      final raw = await secrets.read(_key);
      if (raw == null) return null;
      final tokens = AuthTokens.fromJson((jsonDecode(raw) as Map).cast<String, Object?>());
      if (tokens.refreshToken.isEmpty && !tokens.accessValid) {
        log.i('auth', 'stored session unusable', tokens.describe());
        await secrets.write(_key, null);
        return null;
      }
      _tokens = tokens;
      log.i('auth', 'session restored', tokens.describe());
      return tokens;
    } catch (e, st) {
      log.e('auth', 'stored session unreadable, dropped', error: e, stack: st);
      await secrets.write(_key, null);
      return null;
    }
  }

  Future<void> signIn(AuthTokens tokens) async {
    _tokens = tokens;
    _lastEnd = null;
    await _persist();
    _changes.add(tokens);
  }

  /// Updates the stored session without signalling a new sign-in.
  Future<void> update(AuthTokens tokens) async {
    _tokens = tokens;
    await _persist();
  }

  Future<void> signOut({bool remote = true}) async {
    final tokens = _tokens;
    _tokens = null;
    _lastEnd = SessionEnd.signedOut;
    await secrets.write(_key, null);
    _changes.add(null);
    log.i('auth', 'signed out', {'remote': remote});
    if (remote && tokens != null) unawaited(keycloak.logout(tokens));
  }

  @override
  Future<String> accessToken({bool forceRefresh = false}) async {
    final tokens = _tokens;
    if (tokens == null) {
      throw AppFailure(FailureKind.sessionExpired, code: 'session.none', operation: 'identity');
    }
    if (!forceRefresh && tokens.accessValid) return tokens.accessToken;
    final renewed = await (_refreshing ??= _refresh(tokens).whenComplete(() => _refreshing = null));
    return renewed.accessToken;
  }

  /// Renews ahead of need: at launch and when the app comes back to the
  /// foreground, so a refusal is handled before the user taps "unlock", and
  /// Keycloak's idle timer restarts. Never throws.
  Future<void> warmUp() async {
    final tokens = _tokens;
    if (tokens == null) return;
    if (clock.now().isBefore(tokens.accessExpiresAt.subtract(warmUpMargin))) return;
    try {
      await accessToken(forceRefresh: true);
    } on AppFailure catch (f) {
      log.w('auth', 'warm-up renewal failed', data: f.toLog());
    }
  }

  Future<AuthTokens> _refresh(AuthTokens tokens) async {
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
      log.d('auth', 'access token renewed');
    } on AppFailure catch (f) {
      // Network failures keep the session; a refusal of another session
      // than the current one (signed out meanwhile) changes nothing.
      if (f.kind != FailureKind.sessionExpired || !_isCurrent(tokens)) rethrow;
      renewed = await _relogin(tokens, f);
    }
    // A sign-out, or a sign-out and a new sign-in, during the request wins.
    if (!_isCurrent(tokens)) {
      throw AppFailure(FailureKind.sessionExpired, code: 'session.none', operation: 'identity');
    }
    _tokens = renewed;
    await _persist();
    return renewed;
  }

  Future<AuthTokens> _relogin(AuthTokens tokens, AppFailure refusal) async {
    final again = reauthenticate;
    AuthTokens? fresh;
    if (again != null) {
      log.i('auth', 'refresh refused, silent login', {'errorCode': refusal.code});
      try {
        fresh = await again(tokens);
      } on LoginRefused catch (r) {
        if (_isCurrent(tokens)) {
          await _expire('silent login refused (${r.reason.name})', _endFor(r.reason));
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
      if (_isCurrent(tokens)) {
        await _expire('refresh refused (${refusal.code})', SessionEnd.refused);
      }
      throw refusal;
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

  /// Whether [tokens] is still the session in place; [update] keeps the
  /// same refresh token.
  bool _isCurrent(AuthTokens tokens) => _tokens?.refreshToken == tokens.refreshToken;

  Future<void> _expire(String why, SessionEnd end) async {
    log.w('auth', 'session ended: $why');
    _tokens = null;
    _lastEnd = end;
    await secrets.write(_key, null);
    _changes.add(null);
  }

  Future<void> _persist() async {
    final t = _tokens;
    await secrets.write(_key, t == null ? null : jsonEncode(t.toJson()));
  }
}
