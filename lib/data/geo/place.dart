import 'package:latlong2/latlong.dart';

import '../../core/geo.dart';
import '../../core/json.dart';

/// What a search result is, for its icon and wording.
enum PlaceKind {
  /// A house number on a street.
  address,
  street,

  /// A named place: a shop, a monument, a school.
  poi,

  /// A train, metro, tram or bus stop.
  transit,

  /// A quarter, a square, a locality.
  area,

  /// A town or village.
  city,

  /// A bike-share station of the contract.
  station,

  /// A point the user pressed on the map, whatever is there.
  point,
}

/// A place the user can go to or start from: a geocoder result, a station,
/// or a recent destination.
final class Place {
  const Place({
    required this.label,
    required this.position,
    required this.kind,
    this.detail = '',
    this.station,
  });

  /// What the user recognises: `Théâtre du Capitole`, `12 Rue de Metz`.
  final String label;

  /// Where it is: `Rue du Poids de l'Huile, Toulouse`, `31000 Toulouse`.
  /// May be empty.
  final String detail;
  final LatLng position;
  final PlaceKind kind;

  /// Station number, for [PlaceKind.station].
  final int? station;

  /// Two places closer than this with the same label are one.
  static const sameRadius = 100.0;

  /// Same station, or same label at about the same spot.
  bool sameAs(Place other) {
    if (station != null || other.station != null) return station == other.station;
    return label == other.label && metresBetween(position, other.position) < sameRadius;
  }

  Map<String, Object?> toJson() => {
    'label': label,
    if (detail.isNotEmpty) 'detail': detail,
    'lat': position.latitude,
    'lng': position.longitude,
    'kind': kind.name,
    'station': ?station,
  };

  /// Reads [toJson]'s output; null when the entry is unusable.
  static Place? fromJson(Object? json) {
    if (json is! Map) return null;
    final j = json.cast<String, Object?>();
    final label = j.str('label');
    final lat = j.number('lat');
    final lng = j.number('lng');
    if (label == null || label.isEmpty || lat == null || lng == null) return null;
    final kindName = j.str('kind');
    return Place(
      label: label,
      detail: j.str('detail') ?? '',
      position: LatLng(lat, lng),
      kind: PlaceKind.values.firstWhere((k) => k.name == kindName, orElse: () => PlaceKind.poi),
      station: j.integer('station'),
    );
  }

  @override
  String toString() => 'Place(${kind.name}, $label)';
}
