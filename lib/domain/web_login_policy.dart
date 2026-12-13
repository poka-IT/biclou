import '../data/api/api_config.dart';

/// What the login web view does with a navigation.
enum WebLoginNavigation {
  /// The redirect URI: the login is over. Intercepted, never loaded.
  finish,

  /// Loaded in the web view.
  load,

  /// Not loaded: handed to the system (browser, mail, phone).
  outside,
}

/// Hosts of the identity providers the realm's brokers send to, measured
/// on 2026-12-13 by following `/broker/{alias}/login` (docs/api.md §2.2):
/// `toulouse-tisseo`, `besancon-ginko`, `lyon-apple`, `lyon-google`.
const webLoginProviderHosts = {
  'authentification-client.tisseo.fr',
  'connect.ginko.voyage',
  'appleid.apple.com',
  'accounts.google.com',
};

final _realm = Uri.parse(ApiConfig.realm);

/// Where a navigation of the login web view may go (docs/api.md §2.2): the
/// operator's Keycloak realm, the identity providers its brokers send to,
/// and the [redirectUri], which ends the login. Any other page, and any
/// link that is not a web page, leaves the app.
///
/// Only the page itself is kept in: the frames a page embeds load (on
/// Android, the web view asks only for the main frame).
WebLoginNavigation webLoginNavigation(
  Uri url, {
  required String redirectUri,
  required bool mainFrame,
}) {
  if (url.toString().startsWith(redirectUri)) return WebLoginNavigation.finish;
  if (!mainFrame || url.scheme == 'about') return WebLoginNavigation.load;
  if (url.scheme != 'https' || url.port != 443 || url.userInfo.isNotEmpty) {
    return WebLoginNavigation.outside;
  }
  final inRealm =
      url.host == _realm.host &&
      (url.path == _realm.path || url.path.startsWith('${_realm.path}/'));
  if (inRealm || webLoginProviderHosts.contains(url.host)) return WebLoginNavigation.load;
  return WebLoginNavigation.outside;
}
