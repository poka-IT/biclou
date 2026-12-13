import 'package:biclou/core/log/redact.dart';
import 'package:flutter_test/flutter_test.dart';

const _jwt =
    'eyJhbGciOiJSUzI1NiJ9.eyJzdWIiOiJ1c2VyLTEyMyIsImV4cCI6MTc2NTUyODAwMH0.c2lnbmF0dXJlLXZhbHVl';

void main() {
  group('isSecretKey', () {
    test('matches the listed keys whatever their case', () {
      for (final k in [
        'Authorization',
        'Cookie',
        'Set-Cookie',
        'password',
        'code',
        'code_verifier',
        'refreshToken',
        'refresh_token',
        'accessToken',
        'id_token',
        'idToken',
        'id_token_hint',
        'token',
        'key',
        'device_id',
        'state',
        'nonce',
        'session_state',
        'session_code',
        'client_data',
        'client_secret',
        'IBAN',
        'cardNumber',
        'checkoutId',
        'RETURNMAC',
        'Identity',
      ]) {
        expect(isSecretKey(k), isTrue, reason: k);
      }
    });

    test('leaves ordinary keys alone', () {
      for (final k in ['email', 'contract', 'status', 'client_id', 'accountId', 'stationNumber']) {
        expect(isSecretKey(k), isFalse, reason: k);
      }
    });
  });

  group('redactString', () {
    test('replaces a JWT', () {
      expect(redactString('id_token=$_jwt end'), 'id_token=<jwt> end');
    });

    test('masks the value after Taknv1 and Bearer', () {
      expect(redactString('Authorization: Taknv1 abc.def-123'), 'Authorization: Taknv1 <token>');
      expect(redactString('Authorization: Bearer opaque-token'), 'Authorization: Bearer <token>');
      expect(redactString('bearer $_jwt'), 'bearer <token>');
    });

    test('masks an e-mail address, keeping its first letter and domain', () {
      expect(redactString('login jean.dupont+velo@example.org ok'), 'login j***@example.org ok');
    });

    test('masks an address percent-encoded in a URL path', () {
      // The accountId lookup puts the address in the path, `@` as `%40`;
      // the HTTP log line quotes that path (seen on 2026-12-12).
      expect(
        redactString('GET /contracts/toulouse/accounts/jean.dupont%40example.org/id -> 200'),
        'GET /contracts/toulouse/accounts/j***@example.org/id -> 200',
      );
      expect(redactString('to=jean%40EXAMPLE.org'), 'to=j***@EXAMPLE.org');
    });

    test('leaves ordinary text alone', () {
      const s = 'GET /contracts/toulouse/stations -> 200 (471 items)';
      expect(redactString(s), s);
    });

    test('masks an address glued to other address characters from its start', () {
      expect(redactString('to:a.b-c@example.org'), 'to:a***@example.org');
    });

    test('masks a secret parameter of a URL inside a message, up to the next blank', () {
      // An image error quotes the tile URL, which carries the CARTO key.
      expect(
        redactString(
          'HTTP request failed, statusCode: 403, '
          'https://basemaps.cartocdn.com/rastertiles/dark_all/15/1/2.png?key=s3cr3t then retry',
        ),
        'HTTP request failed, statusCode: 403, '
        'https://basemaps.cartocdn.com/rastertiles/dark_all/15/1/2.png?key=<redacted> then retry',
      );
      expect(redactString('"/cb?state=s1&iss=y"'), '"/cb?state=<redacted>&iss=y"');
      expect(redactString('see ?key=<redacted>'), 'see ?key=<redacted>', reason: 'idempotent');
    });

    test('masks the login step parameters a Keycloak transport error quotes', () {
      // client_data is base64 JSON that carries the state of the flow.
      expect(
        redactString(
          'HttpException: Connection closed before full header was received, uri = '
          'https://iam.cyclocity.fr/realms/vls-default/login-actions/authenticate'
          '?session_code=abc-DEF_1&execution=2d1a&client_id=vls-web-toulouse&tab_id=T1'
          '&client_data=eyJydSI6Imh0dHBzOi8v',
        ),
        'HttpException: Connection closed before full header was received, uri = '
        'https://iam.cyclocity.fr/realms/vls-default/login-actions/authenticate'
        '?session_code=<redacted>&execution=2d1a&client_id=vls-web-toulouse&tab_id=T1'
        '&client_data=<redacted>',
      );
    });

    test('runs in linear time on a long unbroken word', () {
      // 80 000 letters without "@" took 37 s with a backtracking pattern.
      final s = 'x' * 200000;
      final sw = Stopwatch()..start();
      expect(redactString(s), s);
      expect(sw.elapsed, lessThan(const Duration(seconds: 2)));
    });
  });

  group('redactUrl', () {
    test('masks secret query and fragment parameters, keeps the others', () {
      expect(
        redactUrl(
          'https://velotoulouse.tisseo.fr/openid_connect_login?state=s1&session_state=x&code=c0de&iss=y',
        ),
        'https://velotoulouse.tisseo.fr/openid_connect_login?state=<redacted>&session_state=<redacted>&code=<redacted>&iss=y',
      );
      expect(
        redactUrl('https://x/cb#access_token=abc&token_type=Bearer'),
        'https://x/cb#access_token=<redacted>&token_type=Bearer',
      );
    });

    test('recognises an encoded key', () {
      expect(redactUrl('https://x/a?%63ode=abc'), 'https://x/a?%63ode=<redacted>');
    });

    test('still masks a JWT or an e-mail in a non-secret parameter', () {
      expect(redactUrl('https://x/a?hint=$_jwt'), 'https://x/a?hint=<jwt>');
      expect(
        redactUrl('https://x/accounts/jean@example.org/id'),
        'https://x/accounts/j***@example.org/id',
      );
    });
  });

  group('redactValue', () {
    test('masks secret keys at any depth, whatever the value type', () {
      final out = redactValue({
        'password': 'hunter2',
        'nested': {
          'refreshToken': 'r',
          'list': [
            {'code': 1234},
            {'ok': 'fine'},
          ],
        },
        'token': {'any': 'map'},
        'state': null,
      });
      expect(out, {
        'password': '<redacted>',
        'nested': {
          'refreshToken': '<redacted>',
          'list': [
            {'code': '<redacted>'},
            {'ok': 'fine'},
          ],
        },
        'token': '<redacted>',
        'state': null,
      });
    });

    test('redacts strings found in values', () {
      expect(redactValue({'msg': 'mail jean@example.org'}), {'msg': 'mail j***@example.org'});
      expect(redactValue(['Bearer abc']), ['Bearer <token>']);
    });

    test('masks the personal fields of a profile write, keeps the rest', () {
      // The body of PATCH /accounts/{id} as AccountPatch sends it.
      final out = redactValue({
        'sex': 'F',
        'firstName': 'Jeanne',
        'lastName': 'Martin',
        'birthDate': '1990-01-01',
        'country': 'FR',
        'zipCode': '31000',
        'city': 'Toulouse',
        'phoneNumber': '+33600000000',
        'address': {'name': '1 rue X', 'complement': 'bât. B'},
      });
      expect(out, {
        'sex': '<redacted>',
        'firstName': '<redacted>',
        'lastName': '<redacted>',
        'birthDate': '<redacted>',
        'country': 'FR',
        'zipCode': '<redacted>',
        'city': 'Toulouse',
        'phoneNumber': '<redacted>',
        'address': '<redacted>',
      });
    });

    test('masks a free-text comment', () {
      expect(redactValue({'rating': 2, 'comment': 'appelez-moi'}), {
        'rating': 2,
        'comment': '<redacted>',
      });
    });

    test('stringifies keys, keeps numbers and booleans', () {
      expect(redactValue({1: 2, 'b': true}), {'1': 2, 'b': true});
    });

    test('keeps the first 50 items of a list', () {
      final out = redactValue(List<int>.generate(80, (i) => i));
      expect(out, List<int>.generate(50, (i) => i));
    });

    test('stops below nine levels', () {
      Object? nested = 'leaf';
      for (var i = 0; i < 12; i++) {
        nested = {'n': nested};
      }
      var cur = redactValue(nested);
      var depth = 0;
      while (cur is Map) {
        cur = cur['n'];
        depth++;
      }
      expect(cur, '<deep>');
      expect(depth, 9);
    });

    test('redactMap returns a string-keyed map', () {
      final Map<String, Object?> out = redactMap({'key': 'k', 'n': 1});
      expect(out, {'key': '<redacted>', 'n': 1});
    });
  });

  group('clip', () {
    test('keeps a short string', () {
      expect(clip('abc'), 'abc');
      expect(clip('abc', 3), 'abc');
    });

    test('cuts a long one and gives its length', () {
      expect(clip('abcdef', 2), 'ab… (6 chars)');
      expect(clip('x' * 2500), startsWith('x' * 2000));
      expect(clip('x' * 2500), endsWith('… (2500 chars)'));
    });
  });

  test('roundCoord keeps three decimals', () {
    expect(roundCoord(43.604652), 43.605);
    expect(roundCoord(1.4444), 1.444);
    expect(roundCoord(-6.266784), -6.267);
    expect(roundCoord(0), 0);
  });
}
