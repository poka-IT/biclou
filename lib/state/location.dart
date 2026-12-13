import 'package:clock/clock.dart';
import 'package:latlong2/latlong.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../core/geo.dart';
import '../core/log/log.dart';
import '../core/log/redact.dart';
import '../core/pref_keys.dart';
import '../domain/nearby.dart';
import 'environment.dart';

part 'location.g.dart';

/// The user's position while someone listens (the map, the planner, the
/// unlock screen). Paused with its listeners, so it does not drain the
/// battery behind other screens. Throws an `AppFailure` of kind `location`
/// when the permission or the service is missing.
@riverpod
Stream<UserLocation> userLocation(Ref ref) async* {
  final source = ref.watch(locationSourceProvider);
  final prefs = ref.watch(preferencesProvider);
  final sw = Stopwatch()..start();
  await source.ensurePermission();
  final permissionMs = sw.elapsedMilliseconds;
  final last = await source.lastKnown();
  log.i('location', 'last known', {
    'found': last != null,
    'permissionMs': permissionMs,
    'ms': sw.elapsedMilliseconds,
    if (last != null) 'ageS': clock.now().difference(last.at).inSeconds,
    if (last != null) 'accuracy': last.accuracy.round(),
  });
  if (last != null) yield last;
  var first = true;
  // `yield*`, not `await for`: an `await for` only lets go of the stream at
  // its next event, which keeps the GPS on as long as the phone does not
  // move (measured on Dart 3.14, 2026-12-12).
  yield* source.positions().map((loc) {
    if (first) {
      first = false;
      log.i('location', 'first fix', {
        'lat': roundCoord(loc.position.latitude),
        'lng': roundCoord(loc.position.longitude),
        'accuracy': loc.accuracy.round(),
      });
    }
    prefs.setString(PrefKeys.lastPosition, formatSavedPosition(loc.position)).ignore();
    return loc;
  });
}

/// The last position saved on disk (about 100 m precision), for the first
/// camera before any fix.
@riverpod
LatLng? savedPosition(Ref ref) =>
    parseSavedPosition(ref.watch(preferencesProvider).getString(PrefKeys.lastPosition));
