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

/// How far from a point pressed on the map a place may lie and still name
/// it. In town the nearest address is within about 30 m; in a park or over
/// the river, about 100 m (Photon `/reverse` in Toulouse, docs/api.md
/// §11.1). Farther, its name would mislead.
const pointNameRadius = 150.0;

/// [point], pressed on the map and provisionally named, renamed after the
/// nearest of [found] (what the geocoder says is there) within
/// [pointNameRadius]: that place's label and detail, the pressed position
/// and kind kept. Null when nothing lies close enough.
Place? namePoint(Place point, Iterable<Place> found) {
  Place? best;
  var bestMetres = pointNameRadius;
  for (final p in found) {
    final d = metresBetween(point.position, p.position);
    if (d <= bestMetres) {
      best = p;
      bestMetres = d;
    }
  }
  if (best == null) return null;
  return Place(label: best.label, detail: best.detail, position: point.position, kind: point.kind);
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

/// Stations of [stations] whose number is in [bookmarks], in the bookmark
/// order, without duplicates. Numbers unknown to the current city are
/// skipped.
List<Station> favoriteStations(Iterable<Station> stations, Iterable<int> bookmarks) {
  final byNumber = <int, Station>{for (final s in stations) s.number: s};
  final seen = <int>{};
  return [
    for (final n in bookmarks)
      if (seen.add(n) && byNumber[n] != null) byNumber[n]!,
  ];
}

/// [recents] without stations whose number is already shown in
/// [favoriteNumbers], so a bookmarked station chosen recently does not
/// appear twice on the search screen.
List<Place> recentsWithoutFavorites(List<Place> recents, Set<int> favoriteNumbers) {
  if (favoriteNumbers.isEmpty) return recents;
  return [
    for (final p in recents)
      if (!(p.kind == PlaceKind.station && p.station != null && favoriteNumbers.contains(p.station)))
        p,
  ];
}
