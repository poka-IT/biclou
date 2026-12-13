import 'package:latlong2/latlong.dart';

import '../core/geo.dart';
import '../data/stations/station.dart';
import 'nearby.dart';

/// Where to leave the bike, seen from where the rider is: what the map
/// shows during a ride without a destination.
final class DockingHint {
  const DockingHint({this.nearest, this.nearestFree});

  /// The closest station, whatever its free docks: the one the rider is
  /// passing by, and whose state they want to know at a glance.
  final NearbyStation? nearest;

  /// The closest station that takes a bike now: returns allowed and at
  /// least one free dock.
  final NearbyStation? nearestFree;

  /// Whether the closest station takes the bike: one card says it all.
  bool get nearestTakesBike =>
      nearest != null &&
      nearestFree != null &&
      nearest!.station.number == nearestFree!.station.number;

  /// The rider is at the closest station, or about to be.
  bool get arriving => nearest != null && nearest!.metres <= approachMetres;

  /// Arriving at a station that takes the bike: the moment to dock it.
  bool get dockingHere => arriving && nearestTakesBike;
}

/// Free docks at or below which a station may fill up before arrival.
const tightDocks = 2;

/// Distance under which the rider is arriving at a station: a block in a
/// city centre, about 30 s by bike, and above the usual GPS error.
const approachMetres = 120.0;

DockingHint dockingHint(Iterable<Station> stations, LatLng from) {
  NearbyStation? nearest;
  NearbyStation? free;
  for (final s in stations) {
    final d = metresBetween(from, s.position);
    if (nearest == null || d < nearest.metres) nearest = NearbyStation(s, d);
    if (s.canReturn && s.stands > 0 && (free == null || d < free.metres)) {
      free = NearbyStation(s, d);
    }
  }
  return DockingHint(nearest: nearest, nearestFree: free);
}

bool isTight(Station s) => s.stands <= tightDocks;

/// Riding time to [n], straight line with the detour factor of `core/geo`.
Duration rideTime(NearbyStation n) => cyclingTime(n.metres);
