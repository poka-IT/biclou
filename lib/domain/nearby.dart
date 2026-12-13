import 'package:latlong2/latlong.dart';

import '../core/geo.dart';
import '../core/log/redact.dart';
import '../data/contract/contract.dart';
import '../data/stations/station.dart';
import 'map_filter.dart';

/// A station with its distance from a point.
final class NearbyStation {
  const NearbyStation(this.station, this.metres);
  final Station station;
  final double metres;

  Duration get walk => walkingTime(metres);
}

/// Beyond this, a station is no longer "near": about two hours on foot.
/// Someone looking at another city from home gets no nearest station there
/// (seen 2026-12-13: Dublin's, from Toulouse, at 1223 km and 353 h).
const nearbyLimitMetres = 10000.0;

/// The nearest station that serves [filter] now, from [from], within
/// [nearbyLimitMetres].
NearbyStation? nearestUsable(Iterable<Station> stations, LatLng from, MapFilter filter) {
  NearbyStation? best;
  for (final s in stations) {
    if (!filter.shows(s) || !filter.usable(s)) continue;
    final d = metresBetween(from, s.position);
    if (d > nearbyLimitMetres) continue;
    if (best == null || d < best.metres) best = NearbyStation(s, d);
  }
  return best;
}

/// [stations] sorted by distance from [from].
List<NearbyStation> byDistance(Iterable<Station> stations, LatLng from) =>
    [for (final s in stations) NearbyStation(s, metresBetween(from, s.position))]
      ..sort((a, b) => a.metres.compareTo(b.metres));

/// The contract whose centre is nearest to [position], within [maxKm].
Contract? nearestContract(Iterable<Contract> contracts, LatLng position, {double maxKm = 40}) {
  Contract? best;
  var bestMetres = double.infinity;
  for (final c in contracts) {
    final center = c.center;
    if (center == null) continue;
    final d = metresBetween(center, position);
    if (d < bestMetres) {
      bestMetres = d;
      best = c;
    }
  }
  return bestMetres <= maxKm * 1000 ? best : null;
}

/// Centre of France, when a contract has no position.
const _franceCenter = LatLng(46.6034, 1.8883);

/// Where the map opens: the last saved position if it lies in the city
/// (within 40 km of its centre), else the city centre.
LatLng initialCenter({required LatLng? saved, required LatLng? cityCenter}) {
  if (saved != null && (cityCenter == null || metresBetween(saved, cityCenter) < 40000)) {
    return saved;
  }
  return cityCenter ?? _franceCenter;
}

/// `lat,lng` rounded to about 100 m, the precision kept on disk.
String formatSavedPosition(LatLng p) => '${roundCoord(p.latitude)},${roundCoord(p.longitude)}';

LatLng? parseSavedPosition(String? raw) {
  final parts = raw?.split(',');
  if (parts == null || parts.length != 2) return null;
  final lat = double.tryParse(parts[0]);
  final lng = double.tryParse(parts[1]);
  return lat == null || lng == null ? null : LatLng(lat, lng);
}
