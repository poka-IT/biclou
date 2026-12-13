import 'dart:io';

import 'package:biclou/core/error/error_codes.dart';
import 'package:biclou/core/error/failure.dart';
import 'package:biclou/data/api/failure_classifier.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('looksLikeHtml', () {
    test('trusts an HTML content type', () {
      expect(looksLikeHtml(contentType: 'text/html; charset=utf-8', body: '{}'), isTrue);
    });

    test('sniffs an HTML body served as JSON (captive portals, WAF pages)', () {
      expect(looksLikeHtml(contentType: 'application/json', body: '<!DOCTYPE html><html>'), isTrue);
      expect(looksLikeHtml(contentType: null, body: '  \n<html lang="fr">'), isTrue);
      expect(looksLikeHtml(contentType: null, body: '<HTML>'), isTrue);
    });

    test('is false for JSON and for nothing', () {
      expect(
        looksLikeHtml(contentType: 'application/vnd.station.v4+json', body: '[{"a":1}]'),
        isFalse,
      );
      expect(looksLikeHtml(contentType: null, body: null), isFalse);
      expect(looksLikeHtml(contentType: null, body: ''), isFalse);
    });
  });

  group('readErrorBody', () {
    test('reads the API format', () {
      final e = readErrorBody(body: '{"code":"role.not.allowed","message":"Forbidden role"}');
      expect(e.code, 'role.not.allowed');
      expect(e.message, 'Forbidden role');
    });

    test('prefers the Bloot-Error-Code header over the body code', () {
      final e = readErrorBody(
        headerCode: 'from.header',
        body: '{"code":"from.body","message":"m"}',
      );
      expect(e.code, 'from.header');
      expect(e.message, 'm');
    });

    test('reads the OAuth format of Keycloak', () {
      final e = readErrorBody(
        body: '{"error":"invalid_grant","error_description":"Token is not active"}',
      );
      expect(e.code, 'invalid_grant');
      expect(e.message, 'Token is not active');
    });

    test('stringifies non-string codes', () {
      expect(readErrorBody(body: '{"code":404,"message":"x"}').code, '404');
    });

    test('ignores HTML, malformed JSON and non-object JSON', () {
      expect(readErrorBody(body: '{"code":"x"}', html: true).code, isNull);
      expect(readErrorBody(body: '{not json').code, isNull);
      expect(readErrorBody(body: '["code"]').code, isNull);
      expect(readErrorBody(body: null).message, isNull);
    });
  });

  group('kindForStatus', () {
    test('contract maintenance wins at any status', () {
      for (final status in [400, 403, 409, 500, 503]) {
        expect(
          kindForStatus(status, code: ApiError.contractMaintenance.code),
          FailureKind.maintenance,
          reason: '$status',
        );
      }
    });

    test('an expired refresh token is an expired session', () {
      expect(
        kindForStatus(400, code: ApiError.expiredRefreshToken.code),
        FailureKind.sessionExpired,
      );
    });

    test('401 means an expired session on account routes, a refusal elsewhere', () {
      expect(kindForStatus(401, withIdentity: true), FailureKind.sessionExpired);
      expect(kindForStatus(401), FailureKind.forbidden);
    });

    test(
      '403 as a Tomcat page: missing or expired identity on account routes (docs/api.md §3.2)',
      () {
        expect(kindForStatus(403, html: true, withIdentity: true), FailureKind.sessionExpired);
        expect(kindForStatus(403, html: true), FailureKind.forbidden);
      },
    );

    test('403 without code or with role.not.allowed is a refusal', () {
      expect(kindForStatus(403), FailureKind.forbidden);
      expect(kindForStatus(403, code: ApiError.roleNotAllowed.code), FailureKind.forbidden);
    });

    test('403 with a business code is a business refusal', () {
      expect(kindForStatus(403, code: ApiError.maxBikesRented.code), FailureKind.business);
    });

    test('404 is "not found" without code or with an "empty" code', () {
      expect(kindForStatus(404), FailureKind.notFound);
      expect(kindForStatus(404, code: ApiError.statsNotFound.code), FailureKind.notFound);
      expect(
        kindForStatus(404, code: 'stations.exception.station.not.found'),
        FailureKind.business,
      );
    });

    test('408 is a timeout, 429 a rate limit', () {
      expect(kindForStatus(408), FailureKind.timeout);
      expect(kindForStatus(429), FailureKind.rateLimited);
    });

    test('5xx without a business code means the servers are down', () {
      expect(kindForStatus(500), FailureKind.serviceDown);
      expect(kindForStatus(502), FailureKind.serviceDown);
      expect(kindForStatus(503, code: 'x', html: true), FailureKind.serviceDown);
    });

    test('a coded 4xx or 5xx is a business refusal', () {
      expect(kindForStatus(400, code: ApiError.maxBikesRented.code), FailureKind.business);
      expect(kindForStatus(409, code: 'anything'), FailureKind.business);
      expect(kindForStatus(500, code: 'trips.exception.release'), FailureKind.business);
    });
  });

  group('writeCertainlyFailed (docs/api.md §4.4, rules of Vélo\'v+)', () {
    test('a 4xx with a business code means the write did not apply', () {
      expect(writeCertainlyFailed(400, code: ApiError.maxBikesRented.code), isTrue);
      expect(writeCertainlyFailed(403, code: ApiError.roleNotAllowed.code), isTrue);
      expect(writeCertainlyFailed(404, code: 'stations.exception.station.not.found'), isTrue);
      expect(writeCertainlyFailed(409, code: 'x'), isTrue);
    });

    test('a rate limit refused the request before it ran', () {
      expect(writeCertainlyFailed(429), isTrue);
    });

    test('a 5xx leaves the outcome unknown, even with a code', () {
      expect(writeCertainlyFailed(500), isFalse);
      expect(writeCertainlyFailed(500, code: 'trips.exception.release'), isFalse);
      expect(writeCertainlyFailed(503), isFalse);
    });

    test('a bare 4xx, a 408, a 401, a gateway page or a redirect leave it unknown', () {
      expect(writeCertainlyFailed(400), isFalse);
      expect(writeCertainlyFailed(404), isFalse);
      expect(writeCertainlyFailed(408), isFalse);
      expect(writeCertainlyFailed(401), isFalse);
      expect(writeCertainlyFailed(401, code: 'x'), isFalse);
      expect(writeCertainlyFailed(403, code: 'x', html: true), isFalse);
      expect(writeCertainlyFailed(302), isFalse);
    });
  });

  group('shouldRetryStatus', () {
    test('retries gateway errors only', () {
      expect([502, 503, 504].every(shouldRetryStatus), isTrue);
      expect([200, 400, 401, 403, 404, 429, 500].any(shouldRetryStatus), isFalse);
    });
  });

  group('classifyTransport', () {
    DioException dio(DioExceptionType type, [Object? error, String? message]) => DioException(
      requestOptions: RequestOptions(path: '/x'),
      type: type,
      error: error,
      message: message,
    );

    void expectTransport(
      TransportFailure t, {
      required FailureKind kind,
      required String code,
      required bool maybeSent,
      required bool retryable,
    }) {
      expect(t.kind, kind);
      expect(t.code, code);
      expect(t.maybeSent, maybeSent, reason: 'maybeSent');
      expect(t.retryable, retryable, reason: 'retryable');
    }

    test('cancel', () {
      expectTransport(
        classifyTransport(dio(DioExceptionType.cancel)),
        kind: FailureKind.cancelled,
        code: 'dio.cancel',
        maybeSent: false,
        retryable: false,
      );
    });

    test('a connect timeout never reached the server; not retried, the wait is already long', () {
      expectTransport(
        classifyTransport(dio(DioExceptionType.connectionTimeout)),
        kind: FailureKind.timeout,
        code: 'dio.connectionTimeout',
        maybeSent: false,
        retryable: false,
      );
    });

    test('a send timeout may have reached the server', () {
      expectTransport(
        classifyTransport(dio(DioExceptionType.sendTimeout)),
        kind: FailureKind.timeout,
        code: 'dio.sendTimeout',
        maybeSent: true,
        retryable: false,
      );
    });

    test('a receive timeout reached the server and is never retried (Vélo\'v+ rule)', () {
      expectTransport(
        classifyTransport(dio(DioExceptionType.receiveTimeout)),
        kind: FailureKind.timeout,
        code: 'dio.receiveTimeout',
        maybeSent: true,
        retryable: false,
      );
    });

    test('a bad certificate is an insecure network', () {
      expectTransport(
        classifyTransport(dio(DioExceptionType.badCertificate)),
        kind: FailureKind.insecureNetwork,
        code: 'dio.badCertificate',
        maybeSent: false,
        retryable: false,
      );
    });

    test('a TLS handshake failure is an insecure network', () {
      expectTransport(
        classifyTransport(
          dio(
            DioExceptionType.connectionError,
            const HandshakeException('CERTIFICATE_VERIFY_FAILED'),
          ),
        ),
        kind: FailureKind.insecureNetwork,
        code: 'tls',
        maybeSent: false,
        retryable: false,
      );
    });

    test('a failed DNS lookup means no network', () {
      expectTransport(
        classifyTransport(
          dio(
            DioExceptionType.connectionError,
            const SocketException("Failed host lookup: 'api.cyclocity.fr'"),
          ),
        ),
        kind: FailureKind.offline,
        code: 'socket.offline',
        maybeSent: false,
        retryable: false,
      );
      expect(
        classifyTransport(
          dio(DioExceptionType.unknown, const SocketException('Network is unreachable')),
        ).kind,
        FailureKind.offline,
      );
    });

    test('a refused connection means the servers are down', () {
      expectTransport(
        classifyTransport(
          dio(DioExceptionType.connectionError, const SocketException('Connection refused')),
        ),
        kind: FailureKind.serviceDown,
        code: 'socket.refused',
        maybeSent: false,
        retryable: true,
      );
    });

    test(
      'a reset connection was lost after reaching the server, and may have carried the request',
      () {
        expectTransport(
          classifyTransport(
            dio(DioExceptionType.unknown, const SocketException('Connection reset by peer')),
          ),
          kind: FailureKind.connectionLost,
          code: 'socket.reset',
          maybeSent: true,
          retryable: true,
        );
      },
    );

    test('a connection closed before the answer header was lost, the network was there', () {
      // Login form of a Pixel 10a on a working Wi-Fi (user report, 2026-12-13).
      expectTransport(
        classifyTransport(
          dio(
            DioExceptionType.connectionError,
            HttpException(
              'Connection closed before full header was received',
              uri: Uri.parse(
                'https://iam.cyclocity.fr/realms/vls-default/login-actions/authenticate',
              ),
            ),
          ),
        ),
        kind: FailureKind.connectionLost,
        code: 'socket.reset',
        maybeSent: true,
        retryable: true,
      );
    });

    test('any other socket error means no network', () {
      expectTransport(
        classifyTransport(dio(DioExceptionType.connectionError, const SocketException('OS Error'))),
        kind: FailureKind.offline,
        code: 'socket',
        maybeSent: false,
        retryable: false,
      );
    });

    test('anything else is unexpected and may have been sent', () {
      expectTransport(
        classifyTransport(dio(DioExceptionType.unknown, const FormatException('bad'))),
        kind: FailureKind.unexpected,
        code: 'dio.unknown',
        maybeSent: true,
        retryable: false,
      );
      expect(classifyTransport(dio(DioExceptionType.badResponse)).kind, FailureKind.badResponse);
      expect(
        classifyTransport(dio(DioExceptionType.transformTimeout)).kind,
        FailureKind.badResponse,
      );
    });
  });
}
