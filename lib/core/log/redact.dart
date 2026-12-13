/// Strips secrets and personal data from what goes into the log.
///
/// The log is meant to be pulled from a device by a developer or an agent
/// (docs/diagnostics.md), so it may travel. Tokens, passwords, cookies and
/// authorisation codes never enter it; names, phone, birth date, postal
/// address and free-text comments are masked by key; e-mail addresses are
/// masked wherever they appear; GPS positions are rounded to about 100 m by
/// the callers.
library;

const _secretKeys = {
  'authorization',
  'identity',
  'cookie',
  'set-cookie',
  'password',
  'code',
  'code_verifier',
  'refresh_token',
  'refreshtoken',
  'access_token',
  'accesstoken',
  'id_token',
  'idtoken',
  'id_token_hint',
  'token',
  'key',
  'device_id',
  'state',
  'nonce',
  'session_state',
  // Keycloak login steps: the step code, and base64 JSON carrying the state.
  'session_code',
  'client_data',
  'client_secret',
  'iban',
  'cardnumber',
  'checkoutid',
  'returnmac',
};

/// Personal fields the API receives in write bodies (profile, rating
/// comment). The city and country of residence stay: too coarse to point
/// at someone, and useful to read a log.
const _personalKeys = {
  'sex',
  'firstname',
  'lastname',
  'birthdate',
  'phonenumber',
  'phone',
  'address',
  'zipcode',
  'comment',
};

bool _masked(String key) {
  final k = key.toLowerCase();
  return _secretKeys.contains(k) || _personalKeys.contains(k);
}

final _jwt = RegExp(r'eyJ[\w-]{8,}\.[\w-]{8,}\.[\w-]*');
// The lookbehind starts a match only at the beginning of a run of address
// characters, as the leftmost match did anyway, without retrying from every
// position of a long word (quadratic: 37 s on 80 000 letters). `%40` is the
// `@` of an address percent-encoded in a URL path (`/accounts/{email}/id`).
final _email = RegExp(
  r'(?<![A-Za-z0-9._%+-])([A-Za-z0-9._%+-])[A-Za-z0-9._%+-]*(?:@|%40)([A-Za-z0-9.-]+\.[A-Za-z]{2,})',
);
final _bearer = RegExp(r'(Taknv1|Bearer)\s+\S+', caseSensitive: false);
final _queryParam = RegExp(r'([?&#])([^=&#]+)=([^&#]*)');
// In free text a value stops at a blank or a quote too. `<` and `>` belong
// to the value, so that an already masked `key=<redacted>` stays as is.
final _textParam = RegExp(r'''([?&])([A-Za-z_]+)=([^&#\s"']*)''');

bool isSecretKey(String key) => _secretKeys.contains(key.toLowerCase());

/// Masks tokens, e-mail addresses and the secret parameters of URLs quoted
/// in [s] (an image error quotes the tile URL and its key).
String redactString(String s) => s
    .replaceAllMapped(_textParam, (m) => isSecretKey(m[2]!) ? '${m[1]}${m[2]}=<redacted>' : m[0]!)
    .replaceAll(_jwt, '<jwt>')
    .replaceAllMapped(_bearer, (m) => '${m[1]} <token>')
    .replaceAllMapped(_email, (m) => '${m[1]}***@${m[2]}');

/// Masks secret query parameters, e.g. `?code=...&state=...`.
String redactUrl(String url) => redactString(
  url.replaceAllMapped(
    _queryParam,
    (m) => isSecretKey(Uri.decodeQueryComponent(m[2]!)) ? '${m[1]}${m[2]}=<redacted>' : m[0]!,
  ),
);

Object? redactValue(Object? value, {String? key, int depth = 0}) {
  if (key != null && _masked(key) && value != null) return '<redacted>';
  if (depth > 8) return '<deep>';
  return switch (value) {
    String s => redactString(s),
    Map<Object?, Object?> m => {
      for (final e in m.entries)
        '${e.key}': redactValue(e.value, key: '${e.key}', depth: depth + 1),
    },
    List<Object?> l => [for (final e in l.take(50)) redactValue(e, depth: depth + 1)],
    _ => value,
  };
}

Map<String, Object?> redactMap(Map<String, Object?> map) =>
    (redactValue(map) as Map).cast<String, Object?>();

/// Shortens a body for the log, keeping its start.
String clip(String s, [int max = 2000]) =>
    s.length <= max ? s : '${s.substring(0, max)}… (${s.length} chars)';

/// Rounds a coordinate to 3 decimals (about 100 m) before logging it.
double roundCoord(double v) => (v * 1000).roundToDouble() / 1000;
