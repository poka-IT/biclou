import 'package:clock/clock.dart';
import 'package:latlong2/latlong.dart';

/// A position fix.
final class UserLocation {
  const UserLocation(this.position, {required this.accuracy, required this.at});

  final LatLng position;

  /// Metres, 68 % confidence.
  final double accuracy;
  final DateTime at;

  bool get isFresh => clock.now().difference(at) < const Duration(minutes: 2);
}

/// Access to the device position. Implemented with geolocator in
/// `lib/platform/geolocation.dart`, faked in tests.
abstract interface class LocationSource {
  /// Asks for the permission if needed. Throws an `AppFailure` of kind
  /// `location` whose code says what is missing: `location.off`,
  /// `location.denied`, `location.deniedForever`.
  Future<void> ensurePermission();

  Future<UserLocation?> lastKnown();

  /// Fixes as the user moves.
  Stream<UserLocation> positions();

  /// Opens the system screen that can fix a failure of [code].
  Future<void> openSettingsFor(String? code);
}

const _distance = Distance();

/// Metres between two points (great circle).
double metresBetween(LatLng a, LatLng b) => _distance.as(LengthUnit.Meter, a, b);

/// Streets are longer than the straight line by about this factor in a
/// European city centre.
const detourFactor = 1.3;

/// Walking pace, metres per second (4.5 km/h).
const walkingSpeed = 1.25;

/// Cycling pace on city streets, metres per second (15 km/h).
const cyclingSpeed = 4.2;

/// Walking time for a straight-line distance.
Duration walkingTime(double metres) =>
    Duration(seconds: (metres * detourFactor / walkingSpeed).round());

/// Cycling time for a straight-line distance.
Duration cyclingTime(double metres) =>
    Duration(seconds: (metres * detourFactor / cyclingSpeed).round());
