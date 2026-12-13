/// Fixed endpoints and public client credentials of the Cyclocity platform.
///
/// The client code and key are the ones the official Android app for
/// Toulouse ships in its resources (`auth_code`, `auth_key`); they are public
/// by construction. The token they yield lists the 21 contracts in the
/// `ten` of every service of its `prm` claim, so one client token serves
/// every city. This key, unlike the website's, may read
/// `defect-type-groups` (docs/api.md §2.1).
abstract final class ApiConfig {
  static const baseUrl = 'https://api.cyclocity.fr';
  static const clientCode = 'vls.android.toulouse:PRD';
  static const clientKey = 'caffed893427c092a59cf9b0fd5ab3452e22e03da4f25aaca6febde4d3827b7e';

  /// Keycloak realm shared by every contract.
  static const realm = 'https://iam.cyclocity.fr/realms/vls-default';

  /// Client token lifetime announced by the API; renewed a bit earlier.
  static const clientTokenLifetime = Duration(hours: 2);
  static const clientTokenMargin = Duration(minutes: 10);

  static const connectTimeout = Duration(seconds: 8);
  static const readTimeout = Duration(seconds: 12);

  /// A write may legitimately take long (unlock waits for the dock).
  static const writeTimeout = Duration(seconds: 30);

  /// Keycloak web client of a contract. At Lyon the web client avoids the
  /// one-device lock the mobile clients enforce; unverified at Toulouse
  /// (docs/api.md §2.2, §10.1).
  static String keycloakClientId(String contract) => 'vls-web-$contract';
}
