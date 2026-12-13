import 'dart:math';

import 'error_codes.dart';

/// What went wrong, from the user's point of view. Every error that reaches
/// the UI is an [AppFailure] of one of these kinds; the UI picks the wording
/// (see `failure_text.dart`), the log keeps the technical detail.
enum FailureKind {
  /// No network, DNS failure: the request never left.
  offline,

  /// The connection reached the server, then broke before the answer
  /// (reset, closed before the header). The phone's network or the server
  /// may have cut it; the app cannot tell which, so the words blame neither.
  connectionLost,

  /// The operator answered too slowly for a read.
  timeout,

  /// TLS handshake or certificate failure (public Wi-Fi, proxy, clock skew).
  insecureNetwork,

  /// A 2xx or 3xx answered with an HTML page: Wi-Fi login portal, proxy.
  captivePortal,

  /// 500, 502, 503, 504: the operator's servers are failing.
  serviceDown,

  /// The city's service is in maintenance (`inMaintenance` or its error code).
  maintenance,

  /// 429, or the operator's firewall answered with a block page.
  rateLimited,

  /// The account session cannot be renewed: the user must sign in again.
  sessionExpired,

  /// 401 or 403 that a new session would not fix.
  forbidden,

  /// 404 on a resource.
  notFound,

  /// A functional refusal carrying a known or unknown business code.
  business,

  /// A write whose effect is unknown (timeout after sending, gateway error).
  uncertain,

  /// The payload could not be read.
  badResponse,

  /// Location permission refused or location services off.
  location,

  /// The operation was cancelled by the app (screen left, newer request).
  cancelled,

  /// Anything else: a bug on our side.
  unexpected,
}

/// An error the app knows how to explain. Carries a short [ref] that is
/// shown to the user and written in the log, so that a report quoting it
/// leads straight to the log lines.
final class AppFailure implements Exception {
  AppFailure(
    this.kind, {
    this.code,
    this.status,
    this.serverMessage,
    this.operation,
    this.cause,
    this.stack,
    String? ref,
  }) : ref = ref ?? newRef();

  final FailureKind kind;

  /// Business or transport code: `Bloot-Error-Code`, body `code`, or a
  /// local code such as `dio.connectionError`.
  final String? code;

  /// HTTP status when there was a response.
  final int? status;

  /// The server's own message, when it sent one. Never shown verbatim
  /// unless no better wording exists.
  final String? serverMessage;

  /// Which operation failed, e.g. `GET /stations` or `unlock`.
  final String? operation;

  final Object? cause;
  final StackTrace? stack;
  final String ref;

  /// The catalogued meaning of [code], when known.
  ApiError? get apiError => ApiError.fromCode(code);

  bool get isNetwork => switch (kind) {
    FailureKind.offline ||
    FailureKind.connectionLost ||
    FailureKind.timeout ||
    FailureKind.insecureNetwork ||
    FailureKind.captivePortal => true,
    _ => false,
  };

  /// Whether retrying the same request later may succeed.
  bool get isRetryable => switch (kind) {
    FailureKind.offline ||
    FailureKind.connectionLost ||
    FailureKind.timeout ||
    FailureKind.captivePortal ||
    FailureKind.serviceDown ||
    FailureKind.rateLimited ||
    FailureKind.badResponse => true,
    _ => false,
  };

  AppFailure copyWith({FailureKind? kind, String? operation}) => AppFailure(
    kind ?? this.kind,
    code: code,
    status: status,
    serverMessage: serverMessage,
    operation: operation ?? this.operation,
    cause: cause,
    stack: stack,
    ref: ref,
  );

  /// For the log. The code goes under `errorCode`: the redaction masks any
  /// `code` key, which may hold a login or OAuth code.
  Map<String, Object?> toLog() => {
    'kind': kind.name,
    'ref': ref,
    'errorCode': ?code,
    'status': ?status,
    'serverMessage': ?serverMessage,
    'op': ?operation,
    if (cause != null) 'cause': '${cause.runtimeType}: $cause',
  };

  @override
  String toString() =>
      'AppFailure(${kind.name}, code: $code, status: $status, op: $operation, ref: $ref)';

  /// Wraps anything thrown into an [AppFailure].
  static AppFailure from(Object error, [StackTrace? stack, String? operation]) {
    if (error is AppFailure) {
      return operation == null || error.operation != null
          ? error
          : error.copyWith(operation: operation);
    }
    return AppFailure(FailureKind.unexpected, cause: error, stack: stack, operation: operation);
  }
}

const _refAlphabet = '23456789ABCDEFGHJKLMNPQRSTUVWXYZ';
final _random = Random();

/// Six characters, no ambiguous glyphs (0/O, 1/I): easy to read aloud.
String newRef() => String.fromCharCodes(
  List.generate(6, (_) => _refAlphabet.codeUnitAt(_random.nextInt(_refAlphabet.length))),
);
