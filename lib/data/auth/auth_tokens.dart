import 'dart:convert';

import 'package:clock/clock.dart';

import '../../core/json.dart';

/// Tokens of a signed-in account, persisted in the secure storage. A session
/// belongs to one contract: an account of Toulouse does not exist in Lyon.
final class AuthTokens {
  const AuthTokens({
    required this.contract,
    required this.accessToken,
    required this.accessExpiresAt,
    required this.refreshToken,
    required this.refreshExpiresAt,
    required this.idToken,
    required this.clientId,
    this.email,
    this.accountId,
  });

  factory AuthTokens.fromTokenResponse(
    Json json, {
    required String contract,
    required String clientId,
    AuthTokens? previous,
  }) {
    final now = clock.now();
    final expiresIn = json.integer('expires_in') ?? 300;
    final refreshIn = json.integer('refresh_expires_in');
    final access = json.str('access_token') ?? '';
    final claims = jwtClaims(access);
    return AuthTokens(
      contract: contract,
      clientId: clientId,
      accessToken: access,
      accessExpiresAt: now.add(Duration(seconds: expiresIn)),
      refreshToken: json.str('refresh_token') ?? previous?.refreshToken ?? '',
      // refresh_expires_in = 0 means an offline token without expiry.
      refreshExpiresAt: refreshIn == null || refreshIn == 0
          ? null
          : now.add(Duration(seconds: refreshIn)),
      idToken: json.str('id_token') ?? previous?.idToken,
      email: previous?.email ?? _emailFrom(claims),
      accountId: previous?.accountId,
    );
  }

  factory AuthTokens.fromJson(Json json) => AuthTokens(
    contract: json.str('contract') ?? '',
    clientId: json.str('clientId') ?? '',
    accessToken: json.str('accessToken') ?? '',
    accessExpiresAt: DateTime.tryParse(json.str('accessExpiresAt') ?? '') ?? DateTime(0),
    refreshToken: json.str('refreshToken') ?? '',
    refreshExpiresAt: DateTime.tryParse(json.str('refreshExpiresAt') ?? ''),
    idToken: json.str('idToken'),
    email: json.str('email'),
    accountId: json.str('accountId'),
  );

  final String contract;
  final String clientId;
  final String accessToken;
  final DateTime accessExpiresAt;
  final String refreshToken;
  final DateTime? refreshExpiresAt;
  final String? idToken;
  final String? email;
  final String? accountId;

  bool get accessValid =>
      accessToken.isNotEmpty &&
      clock.now().isBefore(accessExpiresAt.subtract(const Duration(seconds: 60)));

  bool get refreshValid =>
      refreshToken.isNotEmpty &&
      (refreshExpiresAt == null || clock.now().isBefore(refreshExpiresAt!));

  AuthTokens copyWith({String? email, String? accountId}) => AuthTokens(
    contract: contract,
    clientId: clientId,
    accessToken: accessToken,
    accessExpiresAt: accessExpiresAt,
    refreshToken: refreshToken,
    refreshExpiresAt: refreshExpiresAt,
    idToken: idToken,
    email: email ?? this.email,
    accountId: accountId ?? this.accountId,
  );

  Json toJson() => {
    'contract': contract,
    'clientId': clientId,
    'accessToken': accessToken,
    'accessExpiresAt': accessExpiresAt.toIso8601String(),
    'refreshToken': refreshToken,
    'refreshExpiresAt': refreshExpiresAt?.toIso8601String(),
    'idToken': idToken,
    'email': email,
    'accountId': accountId,
  };

  /// For the log: what the session is, never what it contains.
  Map<String, Object?> describe() => {
    'contract': contract,
    'client': clientId,
    'accessExpiresAt': accessExpiresAt.toIso8601String(),
    'refreshExpiresAt': refreshExpiresAt?.toIso8601String(),
    'hasAccountId': accountId != null,
  };
}

/// Claims of an uncompressed JWT, without checking its signature.
Json jwtClaims(String jwt) {
  try {
    final parts = jwt.split('.');
    if (parts.length < 2) return const {};
    final payload = utf8.decode(base64Url.decode(base64Url.normalize(parts[1])));
    final json = jsonDecode(payload);
    return json is Map ? json.cast<String, Object?>() : const {};
  } catch (_) {
    return const {};
  }
}

String? _emailFrom(Json claims) {
  for (final key in const ['email', 'preferred_username', 'sub']) {
    final v = claims.str(key);
    if (v != null && v.contains('@')) return v;
  }
  return null;
}
