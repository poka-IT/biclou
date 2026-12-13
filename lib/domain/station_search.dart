import 'package:latlong2/latlong.dart';

import '../core/geo.dart';
import '../data/stations/station.dart';

const _accents = {
  'à': 'a',
  'â': 'a',
  'ä': 'a',
  'á': 'a',
  'ã': 'a',
  'å': 'a',
  'ç': 'c',
  'é': 'e',
  'è': 'e',
  'ê': 'e',
  'ë': 'e',
  'î': 'i',
  'ï': 'i',
  'í': 'i',
  'ì': 'i',
  'ô': 'o',
  'ö': 'o',
  'ó': 'o',
  'ò': 'o',
  'õ': 'o',
  'ø': 'o',
  'û': 'u',
  'ù': 'u',
  'ü': 'u',
  'ú': 'u',
  'ÿ': 'y',
  'ñ': 'n',
  'œ': 'oe',
  'æ': 'ae',
  'š': 's',
  'ž': 'z',
  'č': 'c',
};

final _separators = RegExp(r'[^a-z0-9]+');
final _numberQuery = RegExp(r'^(?:n|no|num)?\s*(\d+)$');

/// Lower case, accents removed, anything but letters and digits turned
/// into single spaces: `Saint-Cyprien, l'Été` reads `saint cyprien l ete`.
String foldForSearch(String s) {
  final lower = s.toLowerCase();
  final b = StringBuffer();
  for (final rune in lower.runes) {
    final c = String.fromCharCode(rune);
    b.write(_accents[c] ?? c);
  }
  return b.toString().replaceAll(_separators, ' ').trim();
}

/// The stations whose name (or, after them, address) matches [query], best
/// first, at most [limit]. Every word typed must start a word of the name,
/// in any order; a name starting with the query ranks first; a number finds
/// that station first. Equal matches are sorted by distance from [near]
/// when given. Local: no network.
List<Station> searchStations(
  Iterable<Station> stations,
  String query, {
  LatLng? near,
  int limit = 5,
}) {
  final q = foldForSearch(query);
  if (q.isEmpty) return const [];
  final tokens = q.split(' ');
  final number = int.tryParse(_numberQuery.firstMatch(q)?.group(1) ?? '');

  bool allStart(List<String> words) => tokens.every((t) => words.any((w) => w.startsWith(t)));

  final ranked = <(int, double, Station)>[];
  for (final s in stations) {
    final name = foldForSearch(s.name);
    final int? rank;
    if (number != null && s.number == number) {
      rank = 0;
    } else if (name.startsWith(q)) {
      rank = 1;
    } else if (allStart(name.split(' '))) {
      rank = 2;
    } else if (s.address.isNotEmpty && allStart(foldForSearch(s.address).split(' '))) {
      rank = 3;
    } else {
      rank = null;
    }
    if (rank == null) continue;
    ranked.add((rank, near == null ? 0 : metresBetween(near, s.position), s));
  }
  ranked.sort((a, b) {
    final byRank = a.$1.compareTo(b.$1);
    if (byRank != 0) return byRank;
    final byDistance = a.$2.compareTo(b.$2);
    return byDistance != 0 ? byDistance : a.$3.name.compareTo(b.$3.name);
  });
  return ranked.take(limit).map((r) => r.$3).toList();
}
