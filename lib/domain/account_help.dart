import '../data/account/models/content.dart';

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
  'ù': 'u',
  'û': 'u',
  'ü': 'u',
  'ú': 'u',
  'ÿ': 'y',
  'ñ': 'n',
  'œ': 'oe',
  'æ': 'ae',
  'ß': 'ss',
};

final _nonWord = RegExp(r'[^a-z0-9]+');

/// [s] lower case, without accents, punctuation turned into single spaces:
/// the form both the query and the FAQ text are compared in.
String foldText(String s) {
  final b = StringBuffer();
  for (final ch in s.toLowerCase().split('')) {
    b.write(_accents[ch] ?? ch);
  }
  return b.toString().replaceAll(_nonWord, ' ').trim();
}

/// The FAQ entries matching [query] in [language]: every word of the query
/// must appear in the question or the answer, accents and case ignored.
/// Matches in the question come first; each group keeps the given order.
/// An empty query returns [faqs] without duplicates.
List<Faq> searchFaqs(Iterable<Faq> faqs, String query, {String language = 'fr'}) {
  final words = foldText(query).split(' ').where((w) => w.isNotEmpty).toList();
  final seen = <String>{};
  final inQuestion = <Faq>[];
  final inAnswer = <Faq>[];
  for (final f in faqs) {
    if (!seen.add(f.id)) continue;
    if (words.isEmpty) {
      inQuestion.add(f);
      continue;
    }
    final entry = f.entryFor(language);
    if (entry == null || (entry.language != null && entry.language != language)) continue;
    final q = foldText(entry.question);
    final all = '$q ${foldText(entry.response)}';
    if (!words.every(all.contains)) continue;
    (words.every(q.contains) ? inQuestion : inAnswer).add(f);
  }
  return [...inQuestion, ...inAnswer];
}

/// Bounds of a message to customer service. Hypothesis: the operator's
/// limit is not documented (docs/api.md §6.6); 2000 characters is what fits
/// a support ticket comfortably.
const supportMessageMin = 10;
const supportMessageMax = 2000;

enum SupportMessageIssue { empty, tooShort, tooLong }

SupportMessageIssue? checkSupportMessage(String raw) {
  final v = raw.trim();
  if (v.isEmpty) return SupportMessageIssue.empty;
  if (v.length < supportMessageMin) return SupportMessageIssue.tooShort;
  if (v.length > supportMessageMax) return SupportMessageIssue.tooLong;
  return null;
}
