/// Turns the operator's upper-case labels into readable French:
/// `00001 - POIDS DE L'HUILE` becomes `Poids de l'Huile`,
/// `12 RUE DU POIDS DE L'HUILE` becomes `12 rue du Poids de l'Huile`.
library;

const _small = {
  'de',
  'du',
  'des',
  'la',
  'le',
  'les',
  'et',
  'à',
  'au',
  'aux',
  'en',
  'sur',
  'sous',
  'par',
  'pour',
  'y',
  'el',
  'del',
  'van',
  'von',
  'der',
  'den',
  'of',
  'the',
  'and',
};

const _streetTypes = {
  'rue',
  'avenue',
  'av',
  'allée',
  'allées',
  'boulevard',
  'bd',
  'place',
  'pl',
  'chemin',
  'route',
  'impasse',
  'quai',
  'cours',
  'square',
  'esplanade',
  'port',
  'pont',
  'rond-point',
  'voie',
  'passage',
  'parvis',
  'promenade',
  'sentier',
  'faubourg',
  'carrefour',
  'calle',
};

const _keepUpper = {
  'SNCF',
  'RER',
  'TER',
  'CHU',
  'IUT',
  'ZAC',
  'ZI',
  'UPS',
  'INSA',
  'ENAC',
  'ISAE',
  'CNRS',
  'MJC',
  'EDF',
  'BNP',
  'II',
  'III',
  'IV',
  'VI',
  'VII',
  'VIII',
  'IX',
  'XI',
  'XII',
  'UT1',
  'UT2',
  'UT3',
  'TBS',
  'SA',
  'CPAM',
  'CAF',
  'ESC',
  'KM',
  'CB',
  'BHV',
  'UGC',
  'IUFM',
};

final _numberPrefix = RegExp(r'^\s*\d+\s*-\s*');
final _spaces = RegExp(r'\s+');
final _wordPart = RegExp(r'([\p{L}\p{N}]+)|([^\p{L}\p{N}]+)', unicode: true);

/// Station name without its number prefix, in title case.
String prettyStationName(String raw) {
  final name = raw.replaceFirst(_numberPrefix, '').trim();
  if (name.isEmpty) return raw.trim();
  return _titleCase(name, streetTypesLower: false);
}

/// Street address in French typographic case.
String prettyAddress(String raw) {
  final a = raw.trim();
  if (a.isEmpty) return a;
  return _titleCase(a, streetTypesLower: true);
}

String _titleCase(String input, {required bool streetTypesLower}) {
  final words = input.replaceAll(_spaces, ' ').split(' ');
  final out = <String>[];
  for (var i = 0; i < words.length; i++) {
    out.add(_word(words[i], first: i == 0, streetTypesLower: streetTypesLower));
  }
  return out.join(' ');
}

String _word(String word, {required bool first, required bool streetTypesLower}) {
  if (word.isEmpty) return word;
  // Words already in mixed case were typed by a human: keep them.
  if (word != word.toUpperCase()) return word;
  final buffer = StringBuffer();
  var partIndex = 0;
  for (final m in _wordPart.allMatches(word)) {
    final part = m[0]!;
    if (m[1] == null) {
      buffer.write(part);
      continue;
    }
    final lower = part.toLowerCase();
    final atStart = first && partIndex == 0;
    final elided =
        partIndex == 0 &&
        (lower == 'l' || lower == 'd') &&
        word.length > 2 &&
        (word[1] == "'" || word[1] == '’');
    if (_keepUpper.contains(part)) {
      buffer.write(part);
    } else if (elided) {
      buffer.write(atStart ? lower.toUpperCase() : lower);
    } else if (!atStart && partIndex == 0 && _small.contains(lower)) {
      buffer.write(lower);
    } else if (!atStart && partIndex == 0 && streetTypesLower && _streetTypes.contains(lower)) {
      buffer.write(lower);
    } else if (RegExp(r'^\d').hasMatch(part)) {
      buffer.write(lower);
    } else {
      buffer.write(lower[0].toUpperCase() + lower.substring(1));
    }
    partIndex++;
  }
  return buffer.toString();
}

/// Operator test furniture that must not reach users.
bool isTestStationName(String raw) => _testWords.hasMatch(raw);

/// Whole words only: "PROTESTANT" or "LES ATELIERS" are real places.
final _testWords = RegExp(r'\b(TEST|ATELIER|WORKSHOP)\b', caseSensitive: false);
