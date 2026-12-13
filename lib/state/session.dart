import 'dart:async';

import 'package:collection/collection.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../data/auth/auth_tokens.dart';
import '../data/auth/keycloak_client.dart';
import '../data/contract/contract.dart';
import 'city.dart';
import 'services.dart';

part 'session.g.dart';

/// Who uses the app, in the city on screen.
sealed class Session {
  const Session();
}

/// The stored sessions are being read (first frames after launch).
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

/// The signed-in cities, by contract name. Holds no token.
final class SignedInCities {
  const SignedInCities.unknown() : known = false, byContract = const {};

  SignedInCities(Map<String, SignedIn> byContract)
    : known = true,
      byContract = Map.unmodifiable(byContract);

  /// False until the stored sessions are read.
  final bool known;
  final Map<String, SignedIn> byContract;

  /// The session of [contract], as the screens of that city see it.
  Session of(String? contract) {
    if (!known) return const SessionUnknown();
    return byContract[contract] ?? const SignedOut();
  }

  /// The signed-in cities other than [contract].
  List<SignedIn> others(String? contract) => [
    for (final s in byContract.values)
      if (s.contract != contract) s,
  ];

  static const _equality = MapEquality<String, SignedIn>();

  @override
  bool operator ==(Object other) =>
      other is SignedInCities &&
      other.known == known &&
      _equality.equals(other.byContract, byContract);

  @override
  int get hashCode => Object.hash(known, _equality.hash(byContract));
}

/// Every city's session, mirrored from the [IdentityStore]: one per city,
/// as many cities as the user wants. The logic (login, account id,
/// persistence, renewal) lives in [SignInService] and [IdentityStore];
/// this notifier exposes it to the UI and never holds a token.
// keepAlive: the sessions live as long as the process.
@Riverpod(keepAlive: true)
class CitySessions extends _$CitySessions {
  @override
  SignedInCities build() {
    final store = ref.watch(identityStoreProvider);
    final sub = store.changes.listen((all) => state = _from(all));
    ref.onDispose(sub.cancel);
    if (store.isRestored) return _from(store.sessions);
    unawaited(
      store.restore().then((all) {
        if (ref.mounted) state = _from(all);
        // Renew now rather than on the first account request: a session
        // Keycloak ended is replaced by a silent login before any screen
        // needs it.
        unawaited(store.warmUp());
      }),
    );
    return const SignedInCities.unknown();
  }

  static SignedInCities _from(Map<String, AuthTokens> all) => SignedInCities({
    for (final MapEntry(key: contract, value: t) in all.entries)
      if (t.accountId case final id?)
        contract: SignedIn(contract: contract, accountId: id, email: t.email),
  });

  /// Ends the session of [contract]; the other cities keep theirs.
  Future<void> signOut(String contract) =>
      _thenSync(ref.read(signInServiceProvider).signOut(contract));

  /// Ends the session of every city.
  Future<void> signOutAll() => _thenSync(ref.read(signInServiceProvider).signOutAll());

  /// Runs [operation], then mirrors the store at once rather than on the
  /// next event of [IdentityStore.changes], so the caller's next frame
  /// already shows the result.
  Future<void> _thenSync(Future<void> operation) async {
    try {
      await operation;
    } finally {
      final store = ref.read(identityStoreProvider);
      if (ref.mounted && store.isRestored) state = _from(store.sessions);
    }
  }
}

/// The session of the city on screen ([cityChoiceProvider]). Switching city
/// switches the session at once, with no new login; a city without one is
/// [SignedOut]. Sign-in adds the city's session to the others.
// keepAlive: the session lives as long as the process.
@Riverpod(keepAlive: true)
class SessionController extends _$SessionController {
  @override
  Session build() => ref.watch(citySessionsProvider).of(ref.watch(cityChoiceProvider));

  /// Throws [LoginRefused] or an `AppFailure`.
  Future<void> signInWithCode({
    required Contract contract,
    required String email,
    required String code,
  }) => ref.read(signInServiceProvider).withCode(contract: contract, email: email, code: code);

  Future<void> completeWebLogin(AuthorizationRequest request, Uri redirect) =>
      ref.read(signInServiceProvider).completeWeb(request, redirect);

  /// Signs out of the city on screen only.
  Future<void> signOut() async {
    final session = state;
    final contract = session is SignedIn ? session.contract : ref.read(cityChoiceProvider);
    if (contract == null) return;
    await ref.read(citySessionsProvider.notifier).signOut(contract);
  }
}

/// The signed-in account of the city on screen, or null. Account-scoped
/// providers watch this, never the session itself, so that a token renewal
/// does not rebuild them, and signing out, switching account or switching
/// city resets them all with no manual invalidation list to maintain.
@riverpod
({String contract, String accountId})? accountKey(Ref ref) {
  final s = ref.watch(sessionControllerProvider);
  return s is SignedIn ? (contract: s.contract, accountId: s.accountId) : null;
}
