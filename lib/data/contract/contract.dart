import 'package:latlong2/latlong.dart';

import '../../core/json.dart';

/// A Cyclocity contract: one city's bike-sharing service (docs/api.md §5.2).
/// Everything city-specific (offers, rules, limits) is read from here or
/// from the contract's other endpoints; nothing is hardcoded per city.
final class Contract {
  const Contract({
    required this.id,
    required this.name,
    required this.commercialName,
    required this.url,
    required this.currency,
    required this.timezone,
    required this.languages,
    required this.center,
    required this.inMaintenance,
    required this.features,
  });

  factory Contract.fromJson(Json json) {
    final geo = json.obj('geoPosition');
    final lat = geo?.number('latitude');
    final lng = geo?.number('longitude');
    final features = <String, String>{};
    for (final f in json.objs('features')) {
      final name = f.str('name');
      if (name == null || f.boolean('active') == false) continue;
      final p = f.obj('parameter');
      final value = p?.str('value') ?? p?.str('defaultValue');
      if (value != null) features[name] = value;
    }
    final languages = [for (final l in json.objs('contractLanguages')) ?l.str('locale')];
    return Contract(
      id: json.integer('id') ?? 0,
      name: json.str('name') ?? '',
      commercialName: json.str('commercialName') ?? json.str('name') ?? '',
      url: json.str('url') ?? '',
      currency: json.str('currency') ?? 'EUR',
      timezone: json.str('timezone') ?? 'Europe/Paris',
      languages: languages.isEmpty ? [json.str('language') ?? 'fr'] : languages,
      center: lat != null && lng != null ? LatLng(lat, lng) : null,
      inMaintenance: json.boolean('inMaintenance') ?? false,
      features: features,
    );
  }

  final int id;

  /// API identifier, e.g. `toulouse`.
  final String name;

  /// Brand shown to users, e.g. `vélôToulouse`.
  final String commercialName;

  /// Official website, also the base of the Keycloak redirect URIs.
  final String url;
  final String currency;
  final String timezone;
  final List<String> languages;
  final LatLng? center;
  final bool inMaintenance;

  /// Active features, name to value (docs/api.md §1.2).
  final Map<String, String> features;

  /// A demo contract of the operator, not a public service.
  static const _hidden = {'jcdecauxbike'};

  /// Whether accounts exist: `keycloak.enabled` is missing only where the
  /// realm has no client for the contract (mulhouse, jcdecauxbike; the
  /// realm refuses `vls-web-mulhouse`). Without it, the city is map only
  /// (docs/api.md §8).
  bool get supportsAccounts => featureBool('keycloak.enabled');
  bool get isPublic => !_hidden.contains(name);

  String get displayName => commercialName.isEmpty ? name : commercialName;

  /// City name for sentences ("à Toulouse"), from the API id.
  String get cityName => switch (name) {
    'bruxelles' => 'Bruxelles',
    'besancon' => 'Besançon',
    'seville' => 'Séville',
    'valence' => 'Valence',
    'lillestrom' => 'Lillestrøm',
    'toyama' => 'Toyama',
    _ => name.isEmpty ? '' : name[0].toUpperCase() + name.substring(1),
  };

  String get loginRedirectUri => '${_baseUrl}openid_connect_login';
  String get logoutRedirectUri => '${_baseUrl}openid_connect_logout';
  String get _baseUrl => url.endsWith('/') ? url : '$url/';

  String? feature(String key) => features[key];

  int? featureInt(String key) => asInt(features[key]);

  bool featureBool(String key) => features[key]?.toLowerCase() == 'true';

  /// Booking lifetime (`bike.booking.duration`, seconds).
  Duration get bookingDuration => Duration(seconds: featureInt('bike.booking.duration') ?? 900);

  /// Maximum distance to a station to release a bike from the app, metres.
  /// The unlock request carries no position, so the check is the app's.
  /// Lyon's server is measured not to check; Toulouse's is not measured
  /// (docs/api.md §6.1).
  int get releaseDistance => featureInt('bike.release.distance') ?? 200;

  /// Whether the official app skips its own distance check for this city
  /// (docs/api.md §6.1).
  bool get geolocationCheckDisabled => featureBool('geolocation.check.disabled');

  int? get defaultShortTermOfferId => featureInt('default.short.term.offer.id');
  String? get supportPhone => feature('crc.phone');
  String? get supportMail => feature('crc.mail.to');
  bool get newsEnabled => featureBool('news.activated.onmobile');
  bool get qrScanEnabled => featureBool('qrcode.scan.enabled');
  int get batteryLowElectric => featureInt('BATTERY.LOW.THRESHOLD.ELECTRICAL') ?? 10;
  int get batteryHighElectric => featureInt('BATTERY.HIGH.THRESHOLD.ELECTRICAL') ?? 60;

  /// Maximum points credit (`rewards.credit.maximum.amount`).
  int? get rewardsMaxCredit => featureInt('rewards.credit.maximum.amount');

  @override
  bool operator ==(Object other) => other is Contract && other.name == name && other.id == id;

  @override
  int get hashCode => Object.hash(id, name);
}
