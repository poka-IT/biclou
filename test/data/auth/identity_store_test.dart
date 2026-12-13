import 'dart:async';
import 'dart:convert';

import 'package:biclou/core/error/failure.dart';
import 'package:biclou/data/auth/auth_tokens.dart';
import 'package:biclou/data/auth/identity_store.dart';
import 'package:biclou/data/auth/keycloak_client.dart';
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';

const _key = 'session.v1';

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
  int refreshes = 0;
  final logouts = <AuthTokens>[];

  @override
  Future<AuthTokens> refresh(AuthTokens current) {
    refreshes++;
    return onRefresh(current);
  }

  @override
  Future<void> logout(AuthTokens tokens) async => logouts.add(tokens);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  final t0 = DateTime.utc(2026, 12, 12, 9);

  AuthTokens session(
    String access, {
    Duration accessLeft = const Duration(minutes: 30),
    Duration? refreshLeft = const Duration(days: 30),
    String refresh = 'refresh-1',
  }) => AuthTokens(
    contract: 'toulouse',
    clientId: 'vls-web-toulouse',
    accessToken: access,
    accessExpiresAt: t0.add(accessLeft),
    refreshToken: refresh,
    refreshExpiresAt: refreshLeft == null ? null : t0.add(refreshLeft),
    idToken: 'id',
  );

  late _Secrets secrets;
  late _Keycloak keycloak;
  late IdentityStore store;
  late List<AuthTokens?> changes;
  late StreamSubscription<AuthTokens?> sub;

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

  String? storedAccess() {
    final raw = secrets.values[_key];
    return raw == null ? null : (jsonDecode(raw) as Map)['accessToken'] as String?;
  }

  group('restore', () {
    test('no stored session', () async {
      expect(await at(store.restore), isNull);
      expect(store.current, isNull);
    });

    test('a valid stored session becomes current', () async {
      secrets.values[_key] = jsonEncode(session('a1').toJson());
      final t = await at(store.restore);
      expect(t!.accessToken, 'a1');
      expect(store.current!.accessToken, 'a1');
    });

    test('an expired access token with a valid refresh token is kept', () async {
      secrets.values[_key] = jsonEncode(
        session('a1', accessLeft: const Duration(hours: -2)).toJson(),
      );
      expect(await at(store.restore), isNotNull);
    });

    test('a session past both local lifetimes is kept: only Keycloak ends it', () async {
      secrets.values[_key] = jsonEncode(
        session(
          'a1',
          accessLeft: const Duration(hours: -2),
          refreshLeft: const Duration(hours: -1),
        ).toJson(),
      );
      expect(await at(store.restore), isNotNull);
      expect(store.current, isNotNull);
    });

    test('a session without refresh token nor valid access token is dropped', () async {
      secrets.values[_key] = jsonEncode(
        session('a1', accessLeft: const Duration(hours: -2), refresh: '').toJson(),
      );
      expect(await at(store.restore), isNull);
      expect(secrets.values, isEmpty);
    });

    test('an unreadable session is dropped', () async {
      secrets.values[_key] = '{not json';
      expect(await at(store.restore), isNull);
      expect(secrets.values, isEmpty);
    });
  });

  group('sign in and out', () {
    test('signIn stores the session and announces it', () async {
      await store.signIn(session('a1'));
      await settle();
      expect(store.current!.accessToken, 'a1');
      expect(storedAccess(), 'a1');
      expect(changes.map((t) => t?.accessToken), ['a1']);
    });

    test('update stores without announcing', () async {
      await store.signIn(session('a1'));
      await store.update(session('a1').copyWith(accountId: 'acc-1'));
      await settle();
      expect(store.current!.accountId, 'acc-1');
      expect((jsonDecode(secrets.values[_key]!) as Map)['accountId'], 'acc-1');
      expect(changes, hasLength(1));
    });

    test('signOut drops the session, announces null and ends the Keycloak session', () async {
      final t = session('a1');
      await store.signIn(t);
      await store.signOut();
      await settle();
      expect(store.current, isNull);
      expect(secrets.values, isEmpty);
      expect(changes.last, isNull);
      expect(keycloak.logouts.single, same(t));
    });

    test('signOut(remote: false) does not call Keycloak', () async {
      await store.signIn(session('a1'));
      await store.signOut(remote: false);
      expect(keycloak.logouts, isEmpty);
    });
  });

  group('accessToken', () {
    test('without a session: sessionExpired', () async {
      await expectLater(
        at(store.accessToken),
        throwsA(failure(FailureKind.sessionExpired, 'session.none')),
      );
    });

    test('a valid access token is returned as it is', () async {
      await store.signIn(session('a1'));
      expect(await at(store.accessToken), 'a1');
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
        return session('a2');
      };
      final calls = at(() => [store.accessToken(), store.accessToken(), store.accessToken()]);
      gate.complete();
      expect(await Future.wait(calls), ['a2', 'a2', 'a2']);
      expect(keycloak.refreshes, 1);
      expect(store.current!.accessToken, 'a2');
      expect(storedAccess(), 'a2');
      await settle();
      expect(changes, isEmpty);
    });

    test('forceRefresh renews a valid token', () async {
      await store.signIn(session('a1'));
      keycloak.onRefresh = (_) async => session('a2');
      expect(await at(() => store.accessToken(forceRefresh: true)), 'a2');
    });

    test('a network failure keeps the session', () async {
      await store.signIn(session('a1', accessLeft: Duration.zero));
      await settle();
      changes.clear();
      keycloak.onRefresh = (_) async =>
          throw AppFailure(FailureKind.offline, code: 'kc.connectionError');
      await expectLater(at(store.accessToken), throwsA(failure(FailureKind.offline)));
      expect(store.current!.accessToken, 'a1');
      expect(storedAccess(), 'a1');
      await settle();
      expect(changes, isEmpty);

      keycloak.onRefresh = (_) async => session('a2');
      expect(await at(store.accessToken), 'a2', reason: 'the next call tries again');
    });

    test('a refused refresh drops the session and announces null', () async {
      await store.signIn(session('a1', accessLeft: Duration.zero));
      await settle();
      changes.clear();
      keycloak.onRefresh = (_) async =>
          throw AppFailure(FailureKind.sessionExpired, status: 400, code: 'kc.invalid_grant');
      await expectLater(
        at(store.accessToken),
        throwsA(failure(FailureKind.sessionExpired, 'kc.invalid_grant')),
      );
      expect(store.current, isNull);
      expect(secrets.values, isEmpty);
      await settle();
      expect(changes, [null]);
    });

    test('a refresh token past its local lifetime is still offered to Keycloak', () async {
      // A wrong clock, or a lifetime Keycloak extended, must not sign out.
      await store.signIn(session('a1', accessLeft: Duration.zero, refreshLeft: Duration.zero));
      keycloak.onRefresh = (_) async => session('a2');
      expect(await at(store.accessToken), 'a2');
      expect(keycloak.refreshes, 1);
    });

    test('a refused refresh records why the session ended', () async {
      await store.signIn(session('a1', accessLeft: Duration.zero));
      keycloak.onRefresh = (_) async =>
          throw AppFailure(FailureKind.sessionExpired, status: 400, code: 'kc.invalid_grant');
      await expectLater(at(store.accessToken), throwsA(isA<AppFailure>()));
      expect(store.lastEnd, SessionEnd.refused);
    });

    test('a sign-out records it', () async {
      await store.signIn(session('a1'));
      await store.signOut(remote: false);
      expect(store.lastEnd, SessionEnd.signedOut);
    });

    test('a sign-out during the refresh wins, and is announced once', () async {
      await store.signIn(session('a1', accessLeft: Duration.zero));
      await settle();
      changes.clear();
      final gate = Completer<AuthTokens>();
      keycloak.onRefresh = (_) => gate.future;
      final pending = at(store.accessToken);
      await settle();
      await store.signOut(remote: false);
      gate.complete(session('a2'));
      await expectLater(pending, throwsA(failure(FailureKind.sessionExpired, 'session.none')));
      expect(store.current, isNull);
      expect(secrets.values, isEmpty);
      await settle();
      expect(changes, [null]);
    });

    test('a new sign-in during the refresh is not replaced by the old session', () async {
      await store.signIn(session('a1', accessLeft: Duration.zero));
      final gate = Completer<AuthTokens>();
      keycloak.onRefresh = (_) => gate.future;
      final pending = at(store.accessToken);
      await settle();
      await store.signOut(remote: false);
      await store.signIn(session('b1', refresh: 'refresh-b'));
      gate.complete(session('a2'));
      await expectLater(pending, throwsA(isA<AppFailure>()));
      expect(store.current!.accessToken, 'b1');
      expect(storedAccess(), 'b1');
    });

    test('a refusal that arrives after a new sign-in does not drop the new session', () async {
      await store.signIn(session('a1', accessLeft: Duration.zero));
      final gate = Completer<AuthTokens>();
      keycloak.onRefresh = (_) => gate.future;
      final pending = at(store.accessToken);
      await settle();
      await store.signOut(remote: false);
      await store.signIn(session('b1', refresh: 'refresh-b'));
      gate.completeError(
        AppFailure(FailureKind.sessionExpired, status: 400, code: 'kc.invalid_grant'),
      );
      await expectLater(pending, throwsA(isA<AppFailure>()));
      expect(store.current!.accessToken, 'b1');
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
      final s = withRelogin((_) async => session('b1', refresh: 'refresh-b'));
      await s.signIn(
        session(
          'a1',
          accessLeft: Duration.zero,
        ).copyWith(email: 'ana@example.org', accountId: 'acc-1'),
      );
      await settle();
      changes.clear();

      expect(await at(s.accessToken), 'b1');
      expect(relogins.single.accessToken, 'a1');
      expect(s.current!.accountId, 'acc-1');
      expect(s.current!.email, 'ana@example.org');
      expect(storedAccess(), 'b1');
      await settle();
      expect(changes, isEmpty, reason: 'no screen sees a sign-out');
    });

    test('concurrent callers share one re-login', () async {
      keycloak.onRefresh = (_) async => throw refused;
      final gate = Completer<AuthTokens?>();
      final s = withRelogin((_) => gate.future);
      await s.signIn(session('a1', accessLeft: Duration.zero));
      final calls = at(() => [s.accessToken(), s.accessToken(), s.accessToken()]);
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
        at(s.accessToken),
        throwsA(failure(FailureKind.sessionExpired, 'kc.invalid_grant')),
      );
      expect(s.current, isNull);
      expect(s.lastEnd, SessionEnd.refused);
      await settle();
      expect(changes, [null]);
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
          at(s.accessToken),
          throwsA(failure(FailureKind.sessionExpired, 'session.relogin.${refusal.name}')),
        );
        expect(s.current, isNull, reason: refusal.name);
        expect(s.lastEnd, end, reason: refusal.name);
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

      await expectLater(at(s.accessToken), throwsA(failure(FailureKind.offline)));
      expect(s.current!.accessToken, 'a1');
      await settle();
      expect(changes, isEmpty);

      offline = false;
      expect(await at(s.accessToken), 'b1');
    });

    test('a sign-out during the re-login wins', () async {
      keycloak.onRefresh = (_) async => throw refused;
      final gate = Completer<AuthTokens?>();
      final s = withRelogin((_) => gate.future);
      await s.signIn(session('a1', accessLeft: Duration.zero));
      final pending = at(s.accessToken);
      await settle();
      await s.signOut(remote: false);
      gate.complete(session('b1', refresh: 'refresh-b'));
      await expectLater(pending, throwsA(failure(FailureKind.sessionExpired, 'session.none')));
      expect(s.current, isNull);
      expect(secrets.values, isEmpty);
    });
  });

  group('warmUp', () {
    test('renews a token that expires within five minutes', () async {
      await store.signIn(session('a1', accessLeft: const Duration(minutes: 4)));
      keycloak.onRefresh = (_) async => session('a2');
      await at(store.warmUp);
      expect(store.current!.accessToken, 'a2');
    });

    test('leaves a fresh token alone', () async {
      await store.signIn(session('a1', accessLeft: const Duration(minutes: 20)));
      await at(store.warmUp);
      expect(keycloak.refreshes, 0);
    });

    test('does nothing signed out, and never throws', () async {
      await at(store.warmUp);
      await store.signIn(session('a1', accessLeft: Duration.zero));
      keycloak.onRefresh = (_) async =>
          throw AppFailure(FailureKind.offline, code: 'socket.offline');
      await at(store.warmUp);
      expect(store.current!.accessToken, 'a1');
    });
  });
}
