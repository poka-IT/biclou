import 'dart:convert';

import '../data/contract/contract.dart';

/// Why the identifier typed on the login form is refused before sending.
enum LoginIdIssue { empty, invalid }

/// Why the secret code typed on the login form is refused before sending.
enum CodeIssue { empty, notSixDigits }

final _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@.]{2,}$');
final _username = RegExp(r'^[^\s@]{3,}$');

/// Checks the login identifier. An e-mail address in general; Keycloak
/// also knows accounts whose username has no `@` (docs/api.md §2.2), so a
/// plain username of 3 characters or more without spaces passes too.
LoginIdIssue? checkLoginId(String raw) {
  final v = raw.trim();
  if (v.isEmpty) return LoginIdIssue.empty;
  if (v.contains('@')) return _email.hasMatch(v) ? null : LoginIdIssue.invalid;
  return _username.hasMatch(v) ? null : LoginIdIssue.invalid;
}

/// The code without the spaces a user may type or paste.
String normalizeCode(String raw) => raw.replaceAll(RegExp(r'\s'), '');

final _sixDigits = RegExp(r'^\d{6}$');

/// The secret code is six digits ("Votre code secret (6 chiffres)",
/// docs/api.md §2.2).
CodeIssue? checkCode(String raw) {
  final v = normalizeCode(raw);
  if (v.isEmpty) return CodeIssue.empty;
  return _sixDigits.hasMatch(v) ? null : CodeIssue.notSixDigits;
}

/// An identity provider of the Keycloak realm, reached with `kc_idp_hint`.
final class IdentityProvider {
  const IdentityProvider({required this.alias, required this.label});

  /// Broker alias, `toulouse-tisseo`.
  final String alias;

  /// Brand shown on the button, `Tisséo`.
  final String label;
}

/// Brokers whose alias is measured (docs/api.md §2.2, MB). Lyon, Séville,
/// Bruxelles, Valence and Amiens show Google and Apple on the login page,
/// with aliases not recorded: those stay reachable through the plain web
/// login page.
const _brokers = {
  'toulouse': IdentityProvider(alias: 'toulouse-tisseo', label: 'Tisséo'),
  'besancon': IdentityProvider(alias: 'besancon-ginko', label: 'Ginko'),
};

/// The identity providers to offer on the login screen of [contract]:
/// those of contracts whose `external_idp.enabled` feature is true.
List<IdentityProvider> identityProviders(Contract contract) {
  if (!contract.featureBool('external_idp.enabled')) return const [];
  final broker = _brokers[contract.name];
  return broker == null ? const [] : [broker];
}

/// What the web-view login opens on.
enum WebLoginMode {
  /// The login page (identity provider buttons included).
  signIn,

  /// The registration form, through `prompt=create` as the Android app
  /// does (docs/api.md §2.2).
  register,

  /// The login page, where the user follows "Code secret oublié ?".
  resetCode,
}

/// The OpenID `prompt` of [mode]: `create` opens Keycloak's registration
/// form directly.
String? webLoginPrompt(WebLoginMode mode) => switch (mode) {
  WebLoginMode.register => 'create',
  WebLoginMode.signIn || WebLoginMode.resetCode => null,
};

/// Whether Keycloak sent the flow back because the client refuses a scope
/// (`offline_access` on a contract that does not grant it): the login is
/// started again with the base scope.
bool isScopeRefusal(Uri redirect) => redirect.queryParameters['error'] == 'invalid_scope';

/// JavaScript run in the login web view: when the device form
/// (`form#vls-form-device-id`) is submitted, its `device_id` takes the
/// installation's id instead of the browser fingerprint `kc_device.js`
/// computes, so that a web login and a headless login bind the same
/// device (docs/api.md §2.2). Best effort: a form submitted before the
/// listener is installed keeps the fingerprint.
String deviceIdScript(String deviceId) {
  final id = jsonEncode(deviceId);
  return '''
(function () {
  if (window.__biclouDeviceId) return;
  window.__biclouDeviceId = true;
  var set = function () {
    var form = document.getElementById('vls-form-device-id');
    if (!form) return;
    var input = form.querySelector('[name="device_id"]');
    if (input) input.value = $id;
  };
  document.addEventListener('submit', function (e) {
    if (e.target && e.target.id === 'vls-form-device-id') set();
  }, true);
  set();
})();
''';
}
