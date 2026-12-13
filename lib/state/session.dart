import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../data/auth/auth_tokens.dart';
import '../data/auth/keycloak_client.dart';
import '../data/contract/contract.dart';
import 'services.dart';

part 'session.g.dart';

/// Who uses the app.
sealed class Session {
  const Session();
}

/// The stored session is being read (first frames after launch).
final class SessionUnknown extends Session {
  const SessionUnknown();
}

final class SignedOut extends Session {
  const SignedOut();
}

final class SignedIn extends Session {
  const SignedIn({required this.contract, required this.accountId, this.email});

  /// Contract the account belongs to.
  final String contract;
  final String accountId;
  final String? email;

  @override
  bool operator ==(Object other) =>
      other is SignedIn && other.contract == contract && other.accountId == accountId;

  @override
  int get hashCode => Object.hash(contract, accountId);
}

/// The session, app-wide, mirrored from the [IdentityStore]. The logic
/// (login, account id, persistence) lives in [SignInService]; this notifier
/// only exposes it to the UI.
// keepAlive: the session lives as long as the process.
@Riverpod(keepAlive: true)
class SessionController extends _$SessionController {
  @override
  Session build() {
    final store = ref.watch(identityStoreProvider);
    final sub = store.changes.listen((t) => state = _from(t));
    ref.onDispose(sub.cancel);
    if (store.current != null) return _from(store.current);
    unawaited(
      store.restore().then((t) {
        if (ref.mounted) state = _from(t);
        // Renew now rather than on the first account request: a session
        // Keycloak ended is replaced by a silent login before any screen
        // needs it.
        if (t != null) unawaited(store.warmUp());
      }),
    );
    return const SessionUnknown();
  }

  static Session _from(AuthTokens? t) {
    final id = t?.accountId;
    if (t == null || id == null) return const SignedOut();
    return SignedIn(contract: t.contract, accountId: id, email: t.email);
  }

  /// Throws [LoginRefused] or an `AppFailure`.
  Future<void> signInWithCode({
    required Contract contract,
    required String email,
    required String code,
  }) => ref.read(signInServiceProvider).withCode(contract: contract, email: email, code: code);

  Future<void> completeWebLogin(AuthorizationRequest request, Uri redirect) =>
      ref.read(signInServiceProvider).completeWeb(request, redirect);

  Future<void> signOut() => ref.read(signInServiceProvider).signOut();
}

/// The signed-in account, or null. Account-scoped providers watch this,
/// never the session itself, so that a token renewal does not rebuild them,
/// and signing out or switching account resets them all with no manual
/// invalidation list to maintain.
@riverpod
({String contract, String accountId})? accountKey(Ref ref) {
  final s = ref.watch(sessionControllerProvider);
  return s is SignedIn ? (contract: s.contract, accountId: s.accountId) : null;
}
