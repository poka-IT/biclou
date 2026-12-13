import 'package:collection/collection.dart';
import 'package:latlong2/latlong.dart';

import '../core/geo.dart';
import '../data/geo/place.dart';
import '../data/stations/station.dart';

/// [places] nearest first from [from], the user's position, which never
/// leaves the phone: the geocoder ranks around the city centre, this sorts
/// on the device. Without a position, the geocoder's order is kept.
List<Place> nearestFirst(List<Place> places, LatLng? from) {
  if (from == null) return places;
  return places.sortedBy<num>((p) => metresBetween(from, p.position));
}

/// Name of the station nearest to [here] within [maxMetres], whatever its
/// state: a landmark for "Ma position · près de …", computed from the
/// stations in memory, without any network.
String? stationNear(Iterable<Station> stations, LatLng here, {double maxMetres = 500}) {
  String? name;
  var best = maxMetres;
  for (final s in stations) {
    final d = metresBetween(here, s.position);
    if (d <= best) {
      best = d;
      name = s.name;
    }
  }
  return name;
}
