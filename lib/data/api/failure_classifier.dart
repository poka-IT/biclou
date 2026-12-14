import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';

import '../../core/error/error_codes.dart';
import '../../core/error/failure.dart';
import '../http/url_loading.dart';

/// How the Cyclocity API and the networks between us and it fail, as pure
/// functions (docs/api.md §3.2, §4.2, §4.4, docs/diagnostics.md). [ApiClient] applies
/// them; they are tested alone in test/data/api/failure_classifier_test.dart.

/// Whether an answer is an HTML page: a captive portal, the operator's
/// firewall, or an error page of a proxy. Sniffed from the body too, since
/// portals often lie about the content type.
bool looksLikeHtml({required String? contentType, required String? body}) {
  if ((contentType ?? '').contains('html')) return true;
  final start = (body ?? '').trimLeft();
  return start.startsWith('<!') || start.startsWith('<html') || start.startsWith('<HTML');
}

/// Code and message of an error answer.
final class ErrorBody {
  const ErrorBody({this.code, this.message});
  final String? code;
  final String? message;
}

/// Reads `{code, message}` (Cyclocity) or `{error, error_description}`
/// (Keycloak). The `Bloot-Error-Code` header, when present, names the code.
ErrorBody readErrorBody({String? headerCode, String? body, bool html = false}) {
  if (html || body == null || body.isEmpty) return ErrorBody(code: headerCode);
  try {
    final json = jsonDecode(body);
    if (json is Map) {
      return ErrorBody(
        code: headerCode ?? (json['code'] ?? json['error'])?.toString(),
        message: (json['message'] ?? json['error_description'])?.toString(),
      );
    }
  } on FormatException {
    // Not JSON: keep the header code only.
  }
  return ErrorBody(code: headerCode);
}

/// The kind of failure an HTTP error status means. [withIdentity] is true
/// when the request carried the account's identity token.
FailureKind kindForStatus(
  int status, {
  String? code,
  bool html = false,
  bool withIdentity = false,
}) {
  final known = ApiError.fromCode(code);
  return switch (status) {
    _ when known == ApiError.contractMaintenance => FailureKind.maintenance,
    _ when known == ApiError.expiredRefreshToken => FailureKind.sessionExpired,
    401 when withIdentity => FailureKind.sessionExpired,
    401 => FailureKind.forbidden,
    // Tomcat's page on /accounts/...: identity missing or expired, account
    // id invalid, or account deleted (docs/api.md §3.2).
    403 when html && withIdentity => FailureKind.sessionExpired,
    403 when html => FailureKind.forbidden,
    403 when code == null || known == ApiError.roleNotAllowed => FailureKind.forbidden,
    404 when code == null || (known?.meansEmpty ?? false) => FailureKind.notFound,
    408 => FailureKind.timeout,
    429 => FailureKind.rateLimited,
    >= 500 when code == null || html => FailureKind.serviceDown,
    _ => FailureKind.business,
  };
}

/// Whether a write answered with an error [status] certainly did not apply.
///
/// Rules of Vélo'v+, learnt in production (docs/api.md §4.4): only a 4xx
/// that carries a business code is a certain refusal. A 5xx (even coded), a
/// bare 4xx, a 408, a 401, a gateway page or a redirect may follow a
/// request that already reached the dock. A 429 is a rate limiter's
/// refusal, by definition before processing (RFC 6585).
bool writeCertainlyFailed(int status, {String? code, bool html = false}) {
  if (status == 429) return true;
  if (status < 400 || status >= 500 || status == 401 || status == 408 || html) return false;
  return code != null && code.isNotEmpty;
}

/// Statuses a read retries (gateways and load balancers between deploys).
bool shouldRetryStatus(int status) => status == 502 || status == 503 || status == 504;

/// A failure before any HTTP status arrived.
final class TransportFailure {
  const TransportFailure(this.kind, this.code, {required this.maybeSent, this.retryable = false});

  final FailureKind kind;
  final String code;

  /// Whether the request may have reached the server.
  final bool maybeSent;

  /// Whether a read may try again: fast failures only. A timeout is never
  /// retried, the user already waited for it (Vélo'v+ rule, docs/api.md §4.2).
  final bool retryable;
}

/// Classifies a transport error from Dio.
TransportFailure classifyTransport(DioException e) {
  final err = e.error;
  // URLSession on iOS: its code says more than the Dio type around it.
  if (err is UrlLoadingError && e.type != DioExceptionType.cancel) {
    return classifyUrlLoadingError(err);
  }
  switch (e.type) {
    case DioExceptionType.cancel:
      return const TransportFailure(FailureKind.cancelled, 'dio.cancel', maybeSent: false);
    case DioExceptionType.connectionTimeout:
      return const TransportFailure(FailureKind.timeout, 'dio.connectionTimeout', maybeSent: false);
    case DioExceptionType.sendTimeout:
      return const TransportFailure(FailureKind.timeout, 'dio.sendTimeout', maybeSent: true);
    case DioExceptionType.receiveTimeout:
      return const TransportFailure(FailureKind.timeout, 'dio.receiveTimeout', maybeSent: true);
    case DioExceptionType.badCertificate:
      return const TransportFailure(
        FailureKind.insecureNetwork,
        'dio.badCertificate',
        maybeSent: false,
      );
    case DioExceptionType.badResponse:
    case DioExceptionType.transformTimeout:
      return TransportFailure(FailureKind.badResponse, 'dio.${e.type.name}', maybeSent: true);
    case DioExceptionType.connectionError:
    case DioExceptionType.unknown:
      final text = '$err ${e.message}'.toLowerCase();
      if (err is HandshakeException || err is TlsException || text.contains('handshake')) {
        return const TransportFailure(FailureKind.insecureNetwork, 'tls', maybeSent: false);
      }
      if (text.contains('failed host lookup') ||
          text.contains('no address associated') ||
          text.contains('network is unreachable') ||
          text.contains('no route to host')) {
        return const TransportFailure(FailureKind.offline, 'socket.offline', maybeSent: false);
      }
      if (text.contains('connection refused')) {
        return const TransportFailure(
          FailureKind.serviceDown,
          'socket.refused',
          maybeSent: false,
          retryable: true,
        );
      }
      if (text.contains('reset') ||
          text.contains('closed') ||
          text.contains('broken pipe') ||
          text.contains('aborted')) {
        return const TransportFailure(
          FailureKind.connectionLost,
          'socket.reset',
          maybeSent: true,
          retryable: true,
        );
      }
      if (err is SocketException) {
        return const TransportFailure(FailureKind.offline, 'socket', maybeSent: false);
      }
      return TransportFailure(FailureKind.unexpected, 'dio.${e.type.name}', maybeSent: true);
  }
}

/// Classifies a failure of URLSession (iOS) with the meanings dart:io's
/// errors have in [classifyTransport]: nothing sent before a connection
/// opens, a refused connection (`-1004`) and a lost one (`-1005`) retried
/// by a read, a lost one maybe sent. The code is `url.<NSURLError name>`.
///
/// One difference: URLSession has a single idle timer for connecting and
/// waiting (`urlSessionIdleTimeout`), so a timeout (`-1001`) does not say
/// whether the request left. It is classified as maybe sent: a write that
/// timed out is uncertain and settled by a read back (docs/api.md §4.4).
TransportFailure classifyUrlLoadingError(UrlLoadingError e) {
  if (e.domain == UrlLoadingError.posixDomain) return _classifyErrno(e.code);
  if (e.domain != UrlLoadingError.urlDomain && e.domain != UrlLoadingError.cfNetworkDomain) {
    return TransportFailure(FailureKind.unexpected, 'url.${e.domain}.${e.code}', maybeSent: true);
  }
  TransportFailure before(FailureKind kind, String name, {bool retryable = false}) =>
      TransportFailure(kind, 'url.$name', maybeSent: false, retryable: retryable);
  TransportFailure after(FailureKind kind, String name, {bool retryable = false}) =>
      TransportFailure(kind, 'url.$name', maybeSent: true, retryable: retryable);
  return switch (e.code) {
    -999 => before(FailureKind.cancelled, 'cancelled'),
    -1000 => before(FailureKind.unexpected, 'badURL'),
    -1001 => after(FailureKind.timeout, 'timedOut'),
    -1002 => before(FailureKind.unexpected, 'unsupportedURL'),
    -1003 => before(FailureKind.offline, 'cannotFindHost'),
    -1004 => before(FailureKind.serviceDown, 'cannotConnectToHost', retryable: true),
    -1005 => after(FailureKind.connectionLost, 'networkConnectionLost', retryable: true),
    -1006 => before(FailureKind.offline, 'dnsLookupFailed'),
    -1007 => after(FailureKind.unexpected, 'httpTooManyRedirects'),
    -1009 => before(FailureKind.offline, 'notConnectedToInternet'),
    -1011 => after(FailureKind.badResponse, 'badServerResponse'),
    -1014 => after(FailureKind.badResponse, 'zeroByteResource'),
    -1015 => after(FailureKind.badResponse, 'cannotDecodeRawData'),
    -1016 => after(FailureKind.badResponse, 'cannotDecodeContentData'),
    -1017 => after(FailureKind.badResponse, 'cannotParseResponse'),
    -1018 => before(FailureKind.offline, 'internationalRoamingOff'),
    -1019 => before(FailureKind.offline, 'callIsActive'),
    -1020 => before(FailureKind.offline, 'dataNotAllowed'),
    -1022 => before(FailureKind.insecureNetwork, 'appTransportSecurityRequiresSecureConnection'),
    -1200 => before(FailureKind.insecureNetwork, 'secureConnectionFailed'),
    -1201 => before(FailureKind.insecureNetwork, 'serverCertificateHasBadDate'),
    -1202 => before(FailureKind.insecureNetwork, 'serverCertificateUntrusted'),
    -1203 => before(FailureKind.insecureNetwork, 'serverCertificateHasUnknownRoot'),
    -1204 => before(FailureKind.insecureNetwork, 'serverCertificateNotYetValid'),
    -1205 => before(FailureKind.insecureNetwork, 'clientCertificateRejected'),
    -1206 => before(FailureKind.insecureNetwork, 'clientCertificateRequired'),
    final code => after(FailureKind.unexpected, '$code'),
  };
}

/// A socket's `errno` (Darwin values), as [classifyTransport] reads the
/// text of a `SocketException`.
TransportFailure _classifyErrno(int errno) {
  final code = 'url.posix.$errno';
  return switch (errno) {
    // ECONNREFUSED
    61 => TransportFailure(FailureKind.serviceDown, code, maybeSent: false, retryable: true),
    // EPIPE, ECONNABORTED, ECONNRESET, ENOTCONN
    32 ||
    53 ||
    54 ||
    57 => TransportFailure(FailureKind.connectionLost, code, maybeSent: true, retryable: true),
    // ENETDOWN, ENETUNREACH, EHOSTUNREACH
    50 || 51 || 65 => TransportFailure(FailureKind.offline, code, maybeSent: false),
    // ETIMEDOUT
    60 => TransportFailure(FailureKind.timeout, code, maybeSent: true),
    _ => TransportFailure(FailureKind.unexpected, code, maybeSent: true),
  };
}
