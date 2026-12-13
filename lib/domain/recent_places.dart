import 'dart:convert';

import '../data/geo/place.dart';

/// Recent destinations kept in the preferences (`PrefKeys.recentPlaces`),
/// most recent first.
const maxRecentPlaces = 8;

/// Reads the saved list. Anything unreadable is dropped, never thrown.
List<Place> decodeRecentPlaces(String? raw) {
  if (raw == null || raw.isEmpty) return const [];
  Object? json;
  try {
    json = jsonDecode(raw);
  } on FormatException {
    return const [];
  }
  if (json is! List) return const [];
  return [for (final e in json) ?Place.fromJson(e)];
}

String encodeRecentPlaces(List<Place> places) =>
    jsonEncode([for (final p in places.take(maxRecentPlaces)) p.toJson()]);

/// [recents] with [place] in front, its older copy removed, at most
/// [maxRecentPlaces].
List<Place> rememberPlace(List<Place> recents, Place place) =>
    [place, ...recents.where((p) => !p.sameAs(place))].take(maxRecentPlaces).toList();
