import 'dart:convert';

import 'package:biclou/data/auth/auth_tokens.dart';
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';

String _b64(String s) => base64Url.encode(utf8.encode(s)).replaceAll('=', '');

/// An unsigned JWT carrying [claims], as Keycloak's tokens look to a client
/// that does not check the signature.
String jwt(Map<String, Object?> claims) =>
    '${_b64('{"alg":"RS256"}')}.${_b64(jsonEncode(claims))}.sig';

void main() {
  final t0 = DateTime.utc(2026, 12, 12, 9);

  T at<T>(DateTime t, T Function() body) => withClock(Clock.fixed(t), body);

  group('fromTokenResponse', () {
    test('reads the Keycloak token response', () {
      final access = jwt({'sub': 'jean@example.org', 'preferred_username': 'jean@example.org'});
      final t = at(
        t0,
        () => AuthTokens.fromTokenResponse(
          {
            'access_token': access,
            'expires_in': 1800,
            'refresh_expires_in': 2592000,
            'refresh_token': 'refresh-1',
            'token_type': 'Bearer',
            'id_token': 'id-1',
            'scope': 'openid email',
          },
          contract: 'toulouse',
          clientId: 'vls-web-toulouse',
        ),
      );
      expect(t.contract, 'toulouse');
      expect(t.clientId, 'vls-web-toulouse');
      expect(t.accessToken, access);
      expect(t.accessExpiresAt, t0.add(const Duration(minutes: 30)));
      expect(t.refreshToken, 'refresh-1');
      expect(t.refreshExpiresAt, t0.add(const Duration(days: 30)));
      expect(t.idToken, 'id-1');
      expect(t.email, 'jean@example.org');
      expect(t.accountId, isNull);
    });

    test('expires_in defaults to 300 s; refresh_expires_in 0 or absent means no expiry', () {
      final t = at(
        t0,
        () => AuthTokens.fromTokenResponse(
          const {'access_token': 'a', 'refresh_token': 'r', 'refresh_expires_in': 0},
          contract: 'toulouse',
          clientId: 'c',
        ),
      );
      expect(t.accessExpiresAt, t0.add(const Duration(seconds: 300)));
      expect(t.refreshExpiresAt, isNull);
      final u = at(
        t0,
        () => AuthTokens.fromTokenResponse(
          const {'access_token': 'a', 'refresh_token': 'r'},
          contract: 'toulouse',
          clientId: 'c',
        ),
      );
      expect(u.refreshExpiresAt, isNull);
    });

    test('a renewal keeps what the answer omits from the previous session', () {
      final previous = AuthTokens(
        contract: 'toulouse',
        clientId: 'c',
        accessToken: 'old',
        accessExpiresAt: t0,
        refreshToken: 'refresh-old',
        refreshExpiresAt: null,
        idToken: 'id-old',
        email: 'kept@example.org',
        accountId: 'acc-1',
      );
      final t = at(
        t0,
        () => AuthTokens.fromTokenResponse(
          {
            'access_token': jwt({'email': 'other@example.org'}),
            'expires_in': 60,
          },
          contract: 'toulouse',
          clientId: 'c',
          previous: previous,
        ),
      );
      expect(t.refreshToken, 'refresh-old');
      expect(t.idToken, 'id-old');
      expect(t.email, 'kept@example.org');
      expect(t.accountId, 'acc-1');
    });

    test('email: the first claim holding an address among email, preferred_username, sub', () {
      AuthTokens from(Map<String, Object?> claims) => AuthTokens.fromTokenResponse(
        {'access_token': jwt(claims)},
        contract: 'toulouse',
        clientId: 'c',
      );
      expect(from({'email': 'a@x.org', 'sub': 'b@x.org'}).email, 'a@x.org');
      expect(from({'preferred_username': 'p@x.org', 'sub': 'uuid'}).email, 'p@x.org');
      expect(from({'preferred_username': 'jean', 'sub': 's@x.org'}).email, 's@x.org');
      expect(from({'preferred_username': 'jean', 'sub': 'uuid'}).email, isNull);
    });

    test('an access token that is not a JWT has no email', () {
      final t = AuthTokens.fromTokenResponse(
        const {'access_token': 'opaque'},
        contract: 'c',
        clientId: 'c',
      );
      expect(t.email, isNull);
    });
  });

  group('validity', () {
    AuthTokens tokens({String access = 'a', String refresh = 'r', DateTime? refreshExpiresAt}) =>
        AuthTokens(
          contract: 'toulouse',
          clientId: 'c',
          accessToken: access,
          accessExpiresAt: t0.add(const Duration(minutes: 30)),
          refreshToken: refresh,
          refreshExpiresAt: refreshExpiresAt,
          idToken: null,
        );

    test('the access token counts as expired 60 s early', () {
      final t = tokens();
      expect(at(t0.add(const Duration(minutes: 28, seconds: 59)), () => t.accessValid), isTrue);
      expect(at(t0.add(const Duration(minutes: 29)), () => t.accessValid), isFalse);
      expect(at(t0.add(const Duration(minutes: 31)), () => t.accessValid), isFalse);
    });

    test('an empty access token is never valid', () {
      expect(at(t0, () => tokens(access: '').accessValid), isFalse);
    });

    test('the refresh token is valid until its expiry, forever without one', () {
      final limited = tokens(refreshExpiresAt: t0.add(const Duration(days: 30)));
      expect(at(t0.add(const Duration(days: 29)), () => limited.refreshValid), isTrue);
      expect(at(t0.add(const Duration(days: 30)), () => limited.refreshValid), isFalse);
      expect(at(t0.add(const Duration(days: 400)), () => tokens().refreshValid), isTrue);
      expect(at(t0, () => tokens(refresh: '').refreshValid), isFalse);
    });
  });

  group('JSON', () {
    test('round trip keeps every field', () {
      final t = AuthTokens(
        contract: 'toulouse',
        clientId: 'vls-web-toulouse',
        accessToken: 'a',
        accessExpiresAt: t0,
        refreshToken: 'r',
        refreshExpiresAt: t0.add(const Duration(days: 30)),
        idToken: 'i',
        email: 'jean@example.org',
        accountId: 'acc-1',
      );
      final back = AuthTokens.fromJson(
        (jsonDecode(jsonEncode(t.toJson())) as Map).cast<String, Object?>(),
      );
      expect(back.toJson(), t.toJson());
      expect(back.accessExpiresAt, t0);
      expect(back.refreshExpiresAt, t0.add(const Duration(days: 30)));
    });

    test('round trip with the optional fields absent', () {
      final t = AuthTokens(
        contract: 'toulouse',
        clientId: 'c',
        accessToken: 'a',
        accessExpiresAt: t0,
        refreshToken: 'r',
        refreshExpiresAt: null,
        idToken: null,
      );
      final back = AuthTokens.fromJson(t.toJson());
      expect(back.refreshExpiresAt, isNull);
      expect(back.idToken, isNull);
      expect(back.email, isNull);
      expect(back.accountId, isNull);
    });

    test('an empty record reads as an expired, empty session', () {
      final t = AuthTokens.fromJson(const {});
      expect(at(t0, () => t.accessValid), isFalse);
      expect(at(t0, () => t.refreshValid), isFalse);
    });

    test('copyWith sets the e-mail and account id only', () {
      final t = AuthTokens.fromJson(const {'accessToken': 'a', 'refreshToken': 'r'});
      final u = t.copyWith(accountId: 'acc-9');
      expect(u.accountId, 'acc-9');
      expect(u.accessToken, 'a');
      expect(u.copyWith(email: 'e@x.org').accountId, 'acc-9');
    });

    test('describe never carries a token', () {
      final d = AuthTokens(
        contract: 'toulouse',
        clientId: 'c',
        accessToken: 'secret-access',
        accessExpiresAt: t0,
        refreshToken: 'secret-refresh',
        refreshExpiresAt: null,
        idToken: 'secret-id',
        email: 'jean@example.org',
      ).describe();
      expect('$d', isNot(contains('secret')));
      expect('$d', isNot(contains('jean')));
    });
  });

  group('jwtClaims', () {
    test('decodes the payload without checking the signature', () {
      expect(jwtClaims(jwt({'sub': 'x', 'n': 1})), {'sub': 'x', 'n': 1});
    });

    test('answers an empty map for anything unreadable', () {
      expect(jwtClaims(''), isEmpty);
      expect(jwtClaims('opaque'), isEmpty);
      expect(jwtClaims('a.!!!.c'), isEmpty);
      expect(jwtClaims('${_b64('{}')}.${_b64('[1,2]')}.s'), isEmpty);
    });
  });
}
