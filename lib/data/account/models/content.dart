/// Contract content readable with the client token alone: station events
/// (closings), the news feed, the FAQ (docs/api.md §5.2, §5.12).
library;

import 'package:xml/xml.dart';

import '../../../core/json.dart';
import '../../../core/log/log.dart';
import 'common.dart';

/// `type` of a contract event (docs/api.md §7.4).
enum EventType {
  closing('CLOSING'),
  unknown('');

  const EventType(this.api);

  final String api;

  static EventType fromApi(String? v) =>
      values.firstWhere((e) => e.api == v, orElse: () => unknown);
}

/// `nature` of a contract event (docs/api.md §7.4).
enum EventNature {
  works('WORKS'),
  deterioration('DETERIORATION'),
  unknown('');

  const EventNature(this.api);

  final String api;

  static EventNature fromApi(String? v) =>
      values.firstWhere((e) => e.api == v, orElse: () => unknown);
}

/// A station an event concerns: `{ code, label }`.
final class EventStation {
  const EventStation({required this.code, this.label});

  factory EventStation.fromJson(Json json) =>
      EventStation(code: json.requiredStr('code'), label: json.str('label'));

  final String code;
  final String? label;

  /// [code] as a station number, when it is one.
  int? get number => int.tryParse(code.trim());
}

/// The text of an event: `{ language, title, description }`.
final class EventContent {
  const EventContent({this.language, this.title, this.description});

  factory EventContent.fromJson(Json json) => EventContent(
    language: json.str('language'),
    title: json.str('title'),
    description: json.str('description'),
  );

  final String? language;
  final String? title;
  final String? description;
}

/// A station event, `GET /events?page=0&size=100` (a Spring page) and
/// `GET /events/{id}` (docs/api.md §5.2): closings for works or damage.
final class ContractEvent {
  const ContractEvent({
    required this.id,
    this.type = EventType.unknown,
    this.nature = EventNature.unknown,
    this.startDate,
    this.endDate,
    this.highPriority = false,
    this.stations = const [],
    this.contents = const [],
  });

  factory ContractEvent.fromJson(Json json) {
    final content = json['content'];
    return ContractEvent(
      id: json.requiredStr('id'),
      type: EventType.fromApi(json.str('type')),
      nature: EventNature.fromApi(json.str('nature')),
      startDate: json.date('startDate'),
      endDate: json.date('endDate'),
      highPriority: json.boolean('highPriority') ?? false,
      stations: parseList(json['stations'], EventStation.fromJson, 'event station'),
      // One object per the doc; a list is accepted too.
      contents: content is Map
          ? [EventContent.fromJson(content.cast<String, Object?>())]
          : parseList(content, EventContent.fromJson, 'event content'),
    );
  }

  final String id;
  final EventType type;
  final EventNature nature;
  final DateTime? startDate;

  /// Absent for an open-ended closing.
  final DateTime? endDate;
  final bool highPriority;
  final List<EventStation> stations;
  final List<EventContent> contents;

  /// The text in [language], else the first one.
  EventContent? contentFor(String language) {
    for (final c in contents) {
      if (c.language == language) return c;
    }
    return contents.isEmpty ? null : contents.first;
  }

  bool isActiveAt(DateTime t) =>
      (startDate == null || !t.isBefore(startDate!)) && (endDate == null || t.isBefore(endDate!));

  bool concernsStation(int number) => stations.any((s) => s.number == number);
}

/// An item of the RSS feed `GET /news/feed/MOBILE` (docs/api.md §5.2). The
/// fields are those the operator's website reads: `guid`, `title`,
/// `description`, `link`, `pubDate`, `enclosure@url` and `@type`.
final class NewsItem {
  const NewsItem({
    required this.id,
    required this.title,
    this.description,
    this.link,
    this.publishedAt,
    this.imageUrl,
    this.imageType,
  });

  final String id;
  final String title;

  /// May hold HTML.
  final String? description;
  final String? link;
  final DateTime? publishedAt;
  final String? imageUrl;
  final String? imageType;

  /// Parses an RSS 2.0 document. An empty body is an empty feed; an item
  /// with neither title nor link is skipped and logged. Throws
  /// [XmlException] on malformed XML.
  static List<NewsItem> parseRss(String text) {
    if (text.trim().isEmpty) return const [];
    final doc = XmlDocument.parse(text);
    final out = <NewsItem>[];
    var index = 0;
    for (final item in doc.findAllElements('item')) {
      final i = index++;
      String? child(String name) {
        final t = item.getElement(name)?.innerText.trim();
        return t == null || t.isEmpty ? null : t;
      }

      final title = child('title');
      final link = child('link');
      if (title == null && link == null) {
        log.w('parse', 'skipped news item: no title nor link', data: {'index': i});
        continue;
      }
      final image = item.getElement('enclosure') ?? _mediaElement(item);
      out.add(
        NewsItem(
          id: child('guid') ?? link ?? title!,
          title: title ?? '',
          description: child('description'),
          link: link,
          publishedAt: parseRssDate(child('pubDate')),
          imageUrl: image?.getAttribute('url'),
          imageType: image?.getAttribute('type'),
        ),
      );
    }
    return out;
  }

  static XmlElement? _mediaElement(XmlElement item) {
    for (final e in item.childElements) {
      if ((e.name.local == 'content' || e.name.local == 'thumbnail') &&
          e.getAttribute('url') != null) {
        return e;
      }
    }
    return null;
  }
}

const _months = {
  'jan': 1,
  'feb': 2,
  'mar': 3,
  'apr': 4,
  'may': 5,
  'jun': 6,
  'jul': 7,
  'aug': 8,
  'sep': 9,
  'oct': 10,
  'nov': 11,
  'dec': 12,
};

final _rfc822 = RegExp(
  r'^(?:[A-Za-z]{3},?\s*)?(\d{1,2})\s+([A-Za-z]{3})[A-Za-z]*\.?\s+(\d{2,4})\s+'
  r'(\d{1,2}):(\d{2})(?::(\d{2}))?\s*([A-Za-z]{1,5}|[+-]\d{4})?\s*$',
);

/// An RSS `pubDate` (RFC 822: `Tue, 10 Mar 2026 09:30:00 +0100`), as UTC.
/// A date without a zone is read as UTC; an ISO 8601 date is accepted too.
DateTime? parseRssDate(String? s) {
  if (s == null || s.trim().isEmpty) return null;
  final m = _rfc822.firstMatch(s.trim());
  if (m == null) return parseApiDate(s.trim());
  final month = _months[m[2]!.toLowerCase()];
  if (month == null) return null;
  var year = int.parse(m[3]!);
  if (year < 100) year += 2000;
  final wall = DateTime.utc(
    year,
    month,
    int.parse(m[1]!),
    int.parse(m[4]!),
    int.parse(m[5]!),
    int.parse(m[6] ?? '0'),
  );
  return wall.subtract(_zoneOffset(m[7]));
}

Duration _zoneOffset(String? zone) {
  if (zone == null) return Duration.zero;
  if (zone.startsWith('+') || zone.startsWith('-')) {
    final sign = zone.startsWith('-') ? -1 : 1;
    final minutes = int.parse(zone.substring(1, 3)) * 60 + int.parse(zone.substring(3, 5));
    return Duration(minutes: sign * minutes);
  }
  final hours = switch (zone.toUpperCase()) {
    'CET' => 1,
    'CEST' => 2,
    'EST' => -5,
    'EDT' => -4,
    'CST' => -6,
    'CDT' => -5,
    'MST' => -7,
    'MDT' => -6,
    'PST' => -8,
    'PDT' => -7,
    _ => 0,
  };
  return Duration(hours: hours);
}

/// FAQ topic codes the Android app sends to `faqs/search` (docs/api.md §5.12).
enum FaqTopic {
  ride('RIDE'),
  subscriptions('ABO'),
  payment('PAY'),
  service('VLS'),
  parking('PARKING'),
  rewards('REWARDS');

  const FaqTopic(this.api);

  final String api;
}

/// A question and its answer in one language. Plain text.
final class FaqEntry {
  const FaqEntry({required this.question, required this.response, this.language});

  factory FaqEntry.fromJson(Json json) => FaqEntry(
    question: json.requiredStr('question'),
    response: json.str('response') ?? '',
    language: json.str('language'),
  );

  final String question;
  final String response;
  final String? language;
}

/// `POST /faqs/search` items:
/// `{ id, topicId, topicCode, contractName, rank, contents[] }`.
final class Faq {
  const Faq({
    required this.id,
    this.topicId,
    this.topicCode,
    this.contractName,
    this.rank,
    this.contents = const [],
  });

  factory Faq.fromJson(Json json) => Faq(
    id: json.requiredStr('id'),
    topicId: json.str('topicId'),
    topicCode: json.str('topicCode'),
    contractName: json.str('contractName'),
    rank: json.integer('rank'),
    contents: parseList(json['contents'], FaqEntry.fromJson, 'faq content'),
  );

  final String id;
  final String? topicId;
  final String? topicCode;
  final String? contractName;
  final int? rank;
  final List<FaqEntry> contents;

  /// The entry in [language], else the first one.
  FaqEntry? entryFor(String language) {
    for (final c in contents) {
      if (c.language == language) return c;
    }
    return contents.isEmpty ? null : contents.first;
  }
}
