import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../core/error/failure.dart';
import '../core/geo.dart';
import '../core/log/log.dart';

/// [LocationSource] backed by geolocator.
final class GeolocatorLocationSource implements LocationSource {
  const GeolocatorLocationSource();

  @override
  Future<void> ensurePermission() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      log.i('location', 'location services off');
      throw AppFailure(FailureKind.location, code: 'location.off', operation: 'location');
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      log.i('location', 'permission asked', {'result': permission.name});
    }
    switch (permission) {
      case LocationPermission.denied:
        throw AppFailure(FailureKind.location, code: 'location.denied', operation: 'location');
      case LocationPermission.deniedForever:
        throw AppFailure(
          FailureKind.location,
          code: 'location.deniedForever',
          operation: 'location',
        );
      case LocationPermission.unableToDetermine:
      case LocationPermission.whileInUse:
      case LocationPermission.always:
        return;
    }
  }

  @override
  Future<UserLocation?> lastKnown() async {
    final p = await Geolocator.getLastKnownPosition();
    return p == null ? null : _toLocation(p);
  }

  @override
  Stream<UserLocation> positions() => Geolocator.getPositionStream(
    locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: 8),
  ).map(_toLocation);

  @override
  Future<void> openSettingsFor(String? code) async {
    if (code == 'location.off') {
      await Geolocator.openLocationSettings();
    } else {
      await Geolocator.openAppSettings();
    }
  }

  static UserLocation _toLocation(Position p) =>
      UserLocation(LatLng(p.latitude, p.longitude), accuracy: p.accuracy, at: p.timestamp);
}
