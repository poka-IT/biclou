import 'dart:async';
import 'dart:convert';

import 'package:biclou/core/error/failure.dart';
import 'package:biclou/data/auth/auth_tokens.dart';
import 'package:biclou/data/auth/identity_store.dart';
import 'package:biclou/data/auth/keycloak_client.dart';
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';

const _key = IdentityStore.storageKey;
const _legacy = IdentityStore.legacyKey;

final class _Secrets implements SecretStore {
  _Secrets([Map<String, String>? initial]) : values = {...?initial};

  final Map<String, String> values;
  int writes = 0;

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String? value) async {
    writes++;
    if (value == null) {
      values.remove(key);
    } else {
      values[key] = value;
    }
  }
}

final class _Keycloak implements KeycloakClient {
  Future<AuthTokens> Function(AuthTokens current) onRefresh = (_) async =>
      throw StateError('unexpected refresh');
  final refreshed = <String>[];
  final logouts = <AuthTokens>[];

  int get refreshes => refreshed.length;

  @override
  Future<AuthTokens> refresh(AuthTokens current) {
    refreshed.add(current.contract);
    return onRefresh(current);
  }

  @override
  Future<void> logout(AuthTokens tokens) async => logouts.add(tokens);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  final t0 = DateTime.utc(2026, 12, 12, 9);
  const tls = 'toulouse';
  const lyon = 'lyon';

  AuthTokens session(
    String access, {
    String contract = tls,
    Duration accessLeft = const Duration(minutes: 30),
    Duration? refreshLeft = const Duration(days: 30),
    String refresh = 'refresh-1',
    String? accountId = 'acc-1',
  }) => AuthTokens(
    contract: contract,
    clientId: 'vls-web-$contract',
    accessToken: access,
    accessExpiresAt: t0.add(accessLeft),
    refreshToken: refresh,
    refreshExpiresAt: refreshLeft == null ? null : t0.add(refreshLeft),
    idToken: 'id',
    accountId: accountId,
  );

  late _Secrets secrets;
  late _Keycloak keycloak;
  late IdentityStore store;
  late List<Map<String, AuthTokens>> changes;
  late StreamSubscription<Map<String, AuthTokens>> sub;

  setUp(() {
    secrets = _Secrets();
    keycloak = _Keycloak();
    store = IdentityStore(keycloak: keycloak, secrets: secrets);
    changes = [];
    sub = store.changes.listen(changes.add);
  });

  tearDown(() => sub.cancel());

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  T at<T>(T Function() body) => withClock(Clock.fixed(t0), body);

  Matcher failure(FailureKind kind, [String? code]) => isA<AppFailure>()
      .having((f) => f.kind, 'kind', kind)
      .having((f) => code == null || f.code == code, 'code $code', isTrue);

  Map<String, Object?>? stored(String contract) {
    final raw = secrets.values[_key];
    if (raw == null) return null;
    return ((jsonDecode(raw) as Map)[contract] as Map?)?.cast<String, Object?>();
  }

  String? storedAccess([String contract = tls]) => stored(contract)?['accessToken'] as String?;

  void storeSessions(List<AuthTokens> sessions) =>
      secrets.values[_key] = jsonEncode({for (final s in sessions) s.contract: s.toJson()});

  group('restore', () {
    test('no stored session', () async {
      expect(await at(store.restore), isEmpty);
      expect(store.current(tls), isNull);
      expect(store.isRestored, isTrue);
    });

    test('every stored city becomes current', () async {
      storeSessions([session('a1'), session('l1', contract: lyon, refresh: 'refresh-l')]);
      final all = await at(store.restore);
      expect(all.keys, unorderedEquals([tls, lyon]));
      expect(store.current(tls)!.accessToken, 'a1');
      expect(store.current(lyon)!.accessToken, 'l1');
    });

    test('an expired access token with a valid refresh token is kept', () async {
      storeSessions([session('a1', accessLeft: const Duration(hours: -2))]);
      expect(await at(store.restore), hasLength(1));
    });

    test('a session past both local lifetimes is kept: only Keycloak ends it', () async {
      storeSessions([
        session(
          'a1',
          accessLeft: const Duration(hours: -2),
          refreshLeft: const Duration(hours: -1),
        ),
      ]);
      expect(await at(store.restore), hasLength(1));
      expect(store.current(tls), isNotNull);
    });

    test('a session without refresh token nor valid access token is dropped alone', () async {
      storeSessions([
        session('a1', accessLeft: const Duration(hours: -2), refresh: ''),
        session('l1', contract: lyon),
      ]);
      expect((await at(store.restore)).keys, [lyon]);
      expect(stored(tls), isNull);
      expect(stored(lyon), isNotNull);
    });

    test('a half-open session (no account id) is dropped', () async {
      storeSessions([session('a1', accountId: null)]);
      expect(await at(store.restore), isEmpty);
      expect(secrets.values, isEmpty);
    });

    test('a record filed under another city is dropped', () async {
      secrets.values[_key] = jsonEncode({lyon: session('a1').toJson()});
      expect(await at(store.restore), isEmpty);
    });

    test('an unreadable entry is dropped', () async {
      secrets.values[_key] = '{not json';
      expect(await at(store.restore), isEmpty);
      expect(secrets.values, isEmpty);
    });

    test('a sign-in during the restore is not replaced by the stored session', () async {
      storeSessions([session('a1')]);
      final restoring = at(store.restore);
      await store.signIn(session('a2', refresh: 'refresh-2'));
      await restoring;
      expect(store.current(tls)!.accessToken, 'a2');
      expect(storedAccess(), 'a2');
    });
  });

  group('migration from the single-session format', () {
    test('the Toulouse session of the previous version stays signed in', () async {
      final previous = session('a1').copyWith(email: 'ana@example.org');
      secrets.values[_legacy] = jsonEncode(previous.toJson());

      final all = await at(store.restore);

      expect(all.keys, [tls]);
      final t = store.current(tls)!;
      expect(t.accessToken, 'a1');
      expect(t.refreshToken, 'refresh-1');
      expect(t.accountId, 'acc-1');
      expect(t.email, 'ana@example.org');
      expect(t.clientId, 'vls-web-toulouse');
      expect(secrets.values.containsKey(_legacy), isFalse);
      expect(storedAccess(), 'a1');
      await settle();
      expect(changes, isEmpty, reason: 'a restore is not a sign-in');
    });

    test('a migrated session renews and saves like any other', () async {
      secrets.values[_legacy] = jsonEncode(session('a1', accessLeft: Duration.zero).toJson());
      await at(store.restore);
      keycloak.onRefresh = (_) async => session('a2', refresh: 'refresh-2');
      expect(await at(() => store.accessToken(tls)), 'a2');
      expect(stored(tls)!['refreshToken'], 'refresh-2');
    });

    test('a later launch reads the new format', () async {
      secrets.values[_legacy] = jsonEncode(session('a1').toJson());
      await at(store.restore);
      final again = IdentityStore(keycloak: keycloak, secrets: secrets);
      expect((await at(again.restore)).keys, [tls]);
    });
  });

  group('sign in and out', () {
    test('signIn stores the session of its city and announces it', () async {
      await store.signIn(session('a1'));
      await settle();
      expect(store.current(tls)!.accessToken, 'a1');
      expect(storedAccess(), 'a1');
      expect(changes.single.keys, [tls]);
    });

    test('signing in to another city keeps the first one', () async {
      await store.signIn(session('a1'));
      await store.signIn(session('l1', contract: lyon, refresh: 'refresh-l'));
      await settle();
      expect(store.sessions.keys, unorderedEquals([tls, lyon]));
      expect(storedAccess(tls), 'a1');
      expect(storedAccess(lyon), 'l1');
      expect(changes.last.keys, unorderedEquals([tls, lyon]));
    });

    test('update stores without announcing', () async {
      await store.signIn(session('a1'));
      await store.update(session('a1').copyWith(email: 'ana@example.org'));
      await settle();
      expect(store.current(tls)!.email, 'ana@example.org');
      expect(stored(tls)!['email'], 'ana@example.org');
      expect(changes, hasLength(1));
    });

    test('signOut drops one city, announces it and ends its Keycloak session', () async {
      final t = session('a1');
      await store.signIn(t);
      await store.signIn(session('l1', contract: lyon, refresh: 'refresh-l'));
      await store.signOut(tls);
      await settle();
      expect(store.current(tls), isNull);
      expect(store.current(lyon)!.accessToken, 'l1');
      expect(stored(tls), isNull);
      expect(storedAccess(lyon), 'l1');
      expect(changes.last.keys, [lyon]);
      expect(keycloak.logouts.single, same(t));
    });

    test('signOut(remote: false) does not call Keycloak', () async {
      await store.signIn(session('a1'));
      await store.signOut(tls, remote: false);
      expect(keycloak.logouts, isEmpty);
    });

    test('signOutAll drops every city at once and ends each Keycloak session', () async {
      await store.signIn(session('a1'));
      await store.signIn(session('l1', contract: lyon, refresh: 'refresh-l'));
      await settle();
      changes.clear();
      await store.signOutAll();
      await settle();
      expect(store.sessions, isEmpty);
      expect(secrets.values, isEmpty);
      expect(changes.single, isEmpty);
      expect(keycloak.logouts.map((t) => t.contract), unorderedEquals([tls, lyon]));
      expect(store.lastEnd(tls), SessionEnd.signedOut);
      expect(store.lastEnd(lyon), SessionEnd.signedOut);
    });
  });

  group('accessToken', () {
    test('without a session in this city: sessionExpired', () async {
      await store.signIn(session('l1', contract: lyon));
      await expectLater(
        at(() => store.accessToken(tls)),
        throwsA(failure(FailureKind.sessionExpired, 'session.none')),
      );
    });

    test("each city gets its own token, never another city's", () async {
      await store.signIn(session('a1'));
      await store.signIn(session('l1', contract: lyon, refresh: 'refresh-l'));
      expect(await at(() => store.accessToken(tls)), 'a1');
      expect(await at(() => store.accessToken(lyon)), 'l1');
      expect(keycloak.refreshes, 0);
    });

    test('an expiring token is renewed once for concurrent callers, silently', () async {
      await store.signIn(session('a1', accessLeft: const Duration(seconds: 30)));
      await settle();
      changes.clear();
      final gate = Completer<void>();
      keycloak.onRefresh = (current) async {
        expect(current.accessToken, 'a1');
        await gate.future;
        return session('a2', refresh: 'refresh-2');
      };
      final calls = at(
        () => [store.accessToken(tls), store.accessToken(tls), store.accessToken(tls)],
      );
      gate.complete();
      expect(await Future.wait(calls), ['a2', 'a2', 'a2']);
      expect(keycloak.refreshes, 1);
      expect(store.current(tls)!.accessToken, 'a2');
      expect(storedAccess(), 'a2');
      expect(stored(tls)!['refreshToken'], 'refresh-2', reason: 'the rotated token is saved');
      await settle();
      expect(changes, isEmpty);
    });

    test(
      'two cities renew at the same time, one refresh each, neither waits for the other',
      () async {
        await store.signIn(session('a1', accessLeft: Duration.zero));
        await store.signIn(
          session('l1', contract: lyon, accessLeft: Duration.zero, refresh: 'r-l'),
        );
        final gates = {tls: Completer<void>(), lyon: Completer<void>()};
        keycloak.onRefresh = (current) async {
          await gates[current.contract]!.future;
          return current.contract == tls
              ? session('a2', refresh: 'refresh-2')
              : session('l2', contract: lyon, refresh: 'r-l2');
        };
        final toulouse = at(() => [store.accessToken(tls), store.accessToken(tls)]);
        final lyonCalls = at(() => [store.accessToken(lyon), store.accessToken(lyon)]);
        gates[lyon]!.complete();
        expect(await Future.wait(lyonCalls), [
          'l2',
          'l2',
        ], reason: 'Lyon does not wait for Toulouse');
        gates[tls]!.complete();
        expect(await Future.wait(toulouse), ['a2', 'a2']);
        expect(keycloak.refreshed, unorderedEquals([tls, lyon]));
        expect(stored(tls)!['refreshToken'], 'refresh-2');
        expect(stored(lyon)!['refreshToken'], 'r-l2');
      },
    );

    test('forceRefresh renews a valid token', () async {
      await store.signIn(session('a1'));
      keycloak.onRefresh = (_) async => session('a2');
      expect(await at(() => store.accessToken(tls, forceRefresh: true)), 'a2');
    });

    test('a network failure keeps the session', () async {
      await store.signIn(session('a1', accessLeft: Duration.zero));
      await settle();
      changes.clear();
      keycloak.onRefresh = (_) async =>
          throw AppFailure(FailureKind.offline, code: 'kc.connectionError');
      await expectLater(at(() => store.accessToken(tls)), throwsA(failure(FailureKind.offline)));
      expect(store.current(tls)!.accessToken, 'a1');
      expect(storedAccess(), 'a1');
      await settle();
      expect(changes, isEmpty);

      keycloak.onRefresh = (_) async => session('a2');
      expect(await at(() => store.accessToken(tls)), 'a2', reason: 'the next call tries again');
    });

    test('a refused refresh drops that city only and announces it', () async {
      await store.signIn(session('a1', accessLeft: Duration.zero));
      await store.signIn(session('l1', contract: lyon, refresh: 'refresh-l'));
      await settle();
      changes.clear();
      keycloak.onRefresh = (_) async =>
          throw AppFailure(FailureKind.sessionExpired, status: 400, code: 'kc.invalid_grant');
      await expectLater(
        at(() => store.accessToken(tls)),
        throwsA(failure(FailureKind.sessionExpired, 'kc.invalid_grant')),
      );
      expect(store.current(tls), isNull);
      expect(stored(tls), isNull);
      expect(store.current(lyon)!.accessToken, 'l1');
      expect(storedAccess(lyon), 'l1');
      expect(store.lastEnd(tls), SessionEnd.refused);
      expect(store.lastEnd(lyon), isNull);
      await settle();
      expect(changes.single.keys, [lyon]);
    });

    test('a refresh token past its local lifetime is still offered to Keycloak', () async {
      // A wrong clock, or a lifetime Keycloak extended, must not sign out.
      await store.signIn(session('a1', accessLeft: Duration.zero, refreshLeft: Duration.zero));
      keycloak.onRefresh = (_) async => session('a2');
      expect(await at(() => store.accessToken(tls)), 'a2');
      expect(keycloak.refreshes, 1);
    });

    test('a sign-out records it, for its city', () async {
      await store.signIn(session('a1'));
      await store.signOut(tls, remote: false);
      expect(store.lastEnd(tls), SessionEnd.signedOut);
      expect(store.lastEnd(lyon), isNull);
    });

    test('a sign-out during the refresh wins, and is announced once', () async {
      await store.signIn(session('a1', accessLeft: Duration.zero));
      await settle();
      changes.clear();
      final gate = Completer<AuthTokens>();
      keycloak.onRefresh = (_) => gate.future;
      final pending = at(() => store.accessToken(tls));
      await settle();
      await store.signOut(tls, remote: false);
      gate.complete(session('a2'));
      await expectLater(pending, throwsA(failure(FailureKind.sessionExpired, 'session.none')));
      expect(store.current(tls), isNull);
      expect(secrets.values, isEmpty);
      await settle();
      expect(changes, hasLength(1));
    });

    test('a sign-out of another city during the refresh changes nothing here', () async {
      await store.signIn(session('a1', accessLeft: Duration.zero));
      await store.signIn(session('l1', contract: lyon, refresh: 'refresh-l'));
      final gate = Completer<AuthTokens>();
      keycloak.onRefresh = (_) => gate.future;
      final pending = at(() => store.accessToken(tls));
      await settle();
      await store.signOut(lyon, remote: false);
      gate.complete(session('a2', refresh: 'refresh-2'));
      expect(await pending, 'a2');
      expect(storedAccess(tls), 'a2');
      expect(stored(lyon), isNull);
    });

    test('a new sign-in during the refresh is not replaced by the old session', () async {
      await store.signIn(session('a1', accessLeft: Duration.zero));
      final gate = Completer<AuthTokens>();
      keycloak.onRefresh = (_) => gate.future;
      final pending = at(() => store.accessToken(tls));
      await settle();
      await store.signOut(tls, remote: false);
      await store.signIn(session('b1', refresh: 'refresh-b'));
      gate.complete(session('a2'));
      await expectLater(pending, throwsA(isA<AppFailure>()));
      expect(store.current(tls)!.accessToken, 'b1');
      expect(storedAccess(), 'b1');
    });

    test('a refusal that arrives after a new sign-in does not drop the new session', () async {
      await store.signIn(session('a1', accessLeft: Duration.zero));
      final gate = Completer<AuthTokens>();
      keycloak.onRefresh = (_) => gate.future;
      final pending = at(() => store.accessToken(tls));
      await settle();
      await store.signOut(tls, remote: false);
      await store.signIn(session('b1', refresh: 'refresh-b'));
      gate.completeError(
        AppFailure(FailureKind.sessionExpired, status: 400, code: 'kc.invalid_grant'),
      );
      await expectLater(pending, throwsA(isA<AppFailure>()));
      expect(store.current(tls)!.accessToken, 'b1');
      expect(storedAccess(), 'b1');
    });
  });

  group('silent re-login after a refused refresh', () {
    final refused = AppFailure(FailureKind.sessionExpired, status: 400, code: 'kc.invalid_grant');
    late List<AuthTokens> relogins;

    IdentityStore withRelogin(Future<AuthTokens?> Function(AuthTokens expired) relogin) {
      relogins = [];
      final s = IdentityStore(
        keycloak: keycloak,
        secrets: secrets,
        reauthenticate: (expired) {
          relogins.add(expired);
          return relogin(expired);
        },
      );
      s.changes.listen(changes.add);
      return s;
    }

    test('renews the session unannounced, keeping the account', () async {
      keycloak.onRefresh = (_) async => throw refused;
      final s = withRelogin((_) async => session('b1', refresh: 'refresh-b', accountId: null));
      await s.signIn(session('a1', accessLeft: Duration.zero).copyWith(email: 'ana@example.org'));
      await settle();
      changes.clear();

      expect(await at(() => s.accessToken(tls)), 'b1');
      expect(relogins.single.accessToken, 'a1');
      expect(s.current(tls)!.accountId, 'acc-1');
      expect(s.current(tls)!.email, 'ana@example.org');
      expect(storedAccess(), 'b1');
      await settle();
      expect(changes, isEmpty, reason: 'no screen sees a sign-out');
    });

    test('re-logs in the city whose refresh was refused, with that city', () async {
      keycloak.onRefresh = (current) async =>
          current.contract == lyon ? throw refused : session('a2');
      final s = withRelogin((expired) async => session('l2', contract: lyon, refresh: 'r-l2'));
      await s.signIn(session('a1', accessLeft: Duration.zero));
      await s.signIn(session('l1', contract: lyon, accessLeft: Duration.zero, refresh: 'r-l'));

      expect(await at(() => s.accessToken(lyon)), 'l2');
      expect(relogins.single.contract, lyon);
      expect(storedAccess(tls), 'a1', reason: 'Toulouse untouched');
      expect(await at(() => s.accessToken(tls)), 'a2');
    });

    test('concurrent callers share one re-login', () async {
      keycloak.onRefresh = (_) async => throw refused;
      final gate = Completer<AuthTokens?>();
      final s = withRelogin((_) => gate.future);
      await s.signIn(session('a1', accessLeft: Duration.zero));
      final calls = at(() => [s.accessToken(tls), s.accessToken(tls), s.accessToken(tls)]);
      await settle();
      gate.complete(session('b1', refresh: 'refresh-b'));
      expect(await Future.wait(calls), ['b1', 'b1', 'b1']);
      expect(relogins, hasLength(1));
      expect(keycloak.refreshes, 1);
    });

    test('no stored credentials: the session ends as before', () async {
      keycloak.onRefresh = (_) async => throw refused;
      final s = withRelogin((_) async => null);
      await s.signIn(session('a1', accessLeft: Duration.zero));
      await settle();
      changes.clear();
      await expectLater(
        at(() => s.accessToken(tls)),
        throwsA(failure(FailureKind.sessionExpired, 'kc.invalid_grant')),
      );
      expect(s.current(tls), isNull);
      expect(s.lastEnd(tls), SessionEnd.refused);
      await settle();
      expect(changes.single, isEmpty);
    });

    test('a refused re-login ends the session and says why', () async {
      for (final (refusal, end) in [
        (LoginRefusal.badCredentials, SessionEnd.credentialsChanged),
        (LoginRefusal.otherDevice, SessionEnd.otherDevice),
        (LoginRefusal.locked, SessionEnd.locked),
        (LoginRefusal.needsBrowser, SessionEnd.refused),
      ]) {
        keycloak.onRefresh = (_) async => throw refused;
        final s = withRelogin((_) async => throw LoginRefused(refusal));
        await s.signIn(session('a1', accessLeft: Duration.zero));
        await expectLater(
          at(() => s.accessToken(tls)),
          throwsA(failure(FailureKind.sessionExpired, 'session.relogin.${refusal.name}')),
        );
        expect(s.current(tls), isNull, reason: refusal.name);
        expect(s.lastEnd(tls), end, reason: refusal.name);
      }
    });

    test('a re-login that fails on the network keeps the session for a later try', () async {
      keycloak.onRefresh = (_) async => throw refused;
      var offline = true;
      final s = withRelogin((_) async {
        if (offline) throw AppFailure(FailureKind.offline, code: 'socket.offline');
        return session('b1', refresh: 'refresh-b');
      });
      await s.signIn(session('a1', accessLeft: Duration.zero));
      await settle();
      changes.clear();

      await expectLater(at(() => s.accessToken(tls)), throwsA(failure(FailureKind.offline)));
      expect(s.current(tls)!.accessToken, 'a1');
      await settle();
      expect(changes, isEmpty);

      offline = false;
      expect(await at(() => s.accessToken(tls)), 'b1');
    });

    test('a sign-out during the re-login wins', () async {
      keycloak.onRefresh = (_) async => throw refused;
      final gate = Completer<AuthTokens?>();
      final s = withRelogin((_) => gate.future);
      await s.signIn(session('a1', accessLeft: Duration.zero));
      final pending = at(() => s.accessToken(tls));
      await settle();
      await s.signOut(tls, remote: false);
      gate.complete(session('b1', refresh: 'refresh-b'));
      await expectLater(pending, throwsA(failure(FailureKind.sessionExpired, 'session.none')));
      expect(s.current(tls), isNull);
      expect(secrets.values, isEmpty);
    });
  });

  group('warmUp', () {
    test('renews each city whose token expires within five minutes', () async {
      await store.signIn(session('a1', accessLeft: const Duration(minutes: 4)));
      await store.signIn(
        session('l1', contract: lyon, accessLeft: const Duration(minutes: 20), refresh: 'r-l'),
      );
      keycloak.onRefresh = (_) async => session('a2');
      await at(store.warmUp);
      expect(store.current(tls)!.accessToken, 'a2');
      expect(store.current(lyon)!.accessToken, 'l1');
      expect(keycloak.refreshed, [tls]);
    });

    test('leaves fresh tokens alone', () async {
      await store.signIn(session('a1', accessLeft: const Duration(minutes: 20)));
      await at(store.warmUp);
      expect(keycloak.refreshes, 0);
    });

    test('a failure in one city does not stop the others, and never throws', () async {
      await at(store.warmUp);
      await store.signIn(session('a1', accessLeft: Duration.zero));
      await store.signIn(session('l1', contract: lyon, accessLeft: Duration.zero, refresh: 'r-l'));
      keycloak.onRefresh = (current) async => current.contract == tls
          ? throw AppFailure(FailureKind.offline, code: 'socket.offline')
          : session('l2', contract: lyon, refresh: 'r-l2');
      await at(store.warmUp);
      expect(store.current(tls)!.accessToken, 'a1');
      expect(store.current(lyon)!.accessToken, 'l2');
    });
  });
}
