import 'package:biclou/data/http/url_loading.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const s8 = Duration(seconds: 8);
  const s12 = Duration(seconds: 12);
  const s30 = Duration(seconds: 30);

  group('urlSessionIdleTimeout', () {
    test('is the longest timeout of the request: URLSession has one timer for every phase', () {
      expect(urlSessionIdleTimeout(connect: s8, receive: s12), s12);
      expect(urlSessionIdleTimeout(connect: s12, receive: s8), s12);
    });

    test('counts the send timeout only when a body is sent, as Dio over dart:io', () {
      expect(urlSessionIdleTimeout(connect: s8, send: s30, receive: s12), s12);
      expect(urlSessionIdleTimeout(connect: s8, send: s30, receive: s12, hasBody: true), s30);
    });

    test('ignores unset and zero timeouts, and is null without any', () {
      expect(urlSessionIdleTimeout(connect: Duration.zero, receive: s8), s8);
      expect(urlSessionIdleTimeout(), isNull);
      expect(urlSessionIdleTimeout(connect: Duration.zero, send: s8), isNull);
    });
  });

  group('answerDeadline', () {
    test('adds the phases as dart:io runs them: connect, then send, then receive', () {
      expect(answerDeadline(connect: s8, receive: s12), const Duration(seconds: 20));
      expect(answerDeadline(connect: s8, send: s30, receive: s30), const Duration(seconds: 38));
      expect(
        answerDeadline(connect: s8, send: s30, receive: s30, hasBody: true),
        const Duration(seconds: 68),
      );
    });

    test('is null without any timeout', () {
      expect(answerDeadline(), isNull);
      expect(answerDeadline(receive: Duration.zero), isNull);
      expect(answerDeadline(receive: s12), s12);
    });
  });

  group('followsRedirects', () {
    test('follows for GET and HEAD only, as dart:io', () {
      expect(followsRedirects('GET', requested: true), isTrue);
      expect(followsRedirects('head', requested: true), isTrue);
      for (final m in ['POST', 'PUT', 'PATCH', 'DELETE']) {
        expect(followsRedirects(m, requested: true), isFalse, reason: m);
      }
    });

    test('never when the request says no', () {
      expect(followsRedirects('GET', requested: false), isFalse);
    });
  });

  group('headerValues', () {
    test('splits the Set-Cookie lines Foundation joined with commas, dates kept whole', () {
      // As URLSession reported three Set-Cookie lines (macOS 27.2,
      // CFNetwork 3896, 2026-12-14).
      const joined =
          'AUTH_SESSION_ID=abc.def; Version=1; Path=/realms/x/; SameSite=None; Secure; HttpOnly, '
          'KC_RESTART=; Version=1; Expires=Thu, 01-Jan-1970 00:00:10 GMT; Max-Age=0; '
          'Path=/realms/x/; HttpOnly, KC_STATE=a=b; Path=/';
      expect(headerValues('set-cookie', joined), [
        'AUTH_SESSION_ID=abc.def; Version=1; Path=/realms/x/; SameSite=None; Secure; HttpOnly',
        'KC_RESTART=; Version=1; Expires=Thu, 01-Jan-1970 00:00:10 GMT; Max-Age=0; '
            'Path=/realms/x/; HttpOnly',
        'KC_STATE=a=b; Path=/',
      ]);
    });

    test('keeps an RFC 1123 date whole', () {
      expect(headerValues('Set-Cookie', 'a=1; Expires=Wed, 21 Oct 2026 07:28:00 GMT; Path=/'), [
        'a=1; Expires=Wed, 21 Oct 2026 07:28:00 GMT; Path=/',
      ]);
    });

    test('leaves any other header as one value', () {
      expect(headerValues('x-multi', 'one, two'), ['one, two']);
      expect(headerValues('content-type', 'application/json'), ['application/json']);
    });
  });
}
