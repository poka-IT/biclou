/// Shared enums, list and page parsing, and date formatting for the account
/// models (docs/api.md §3.3, §7.4).
library;

import '../../../core/json.dart';
import '../../../core/log/log.dart';

/// Where an offer is sold or a period was bought (docs/api.md §7.4).
enum Platform {
  mobile('MOBILE'),
  web('WEB'),

  /// Back office and companies.
  private('PRIVATE'),

  /// Station terminal.
  terminal('TERMINAL'),
  unknown('');

  const Platform(this.api);

  final String api;

  static Platform fromApi(String? v) => values.firstWhere((e) => e.api == v, orElse: () => unknown);
}

/// Offer and subscription type (docs/api.md §7.4).
enum PlanType {
  /// Short term: ticket, day pass.
  st('ST'),

  /// Long term: yearly subscription.
  lt('LT'),
  ct('CT'),
  vu('VU'),

  /// Long-term bike rental.
  ub('UB'),

  /// Removable e-bike battery.
  battery('BATTERY'),
  parking('PARKING'),
  unknown('');

  const PlanType(this.api);

  final String api;

  static PlanType fromApi(String? v) => values.firstWhere((e) => e.api == v, orElse: () => unknown);
}

/// Money or points movement direction (DC §5.7, §5.8; docs/api.md §7.4).
enum Direction {
  debit('DEBIT'),
  credit('CREDIT'),
  unknown('');

  const Direction(this.api);

  final String api;

  static Direction fromApi(String? v) =>
      values.firstWhere((e) => e.api == v, orElse: () => unknown);
}

/// Payment means (docs/api.md §7.4).
enum PaymentMethod {
  /// Bank card.
  cb('CB'),

  /// SEPA direct debit.
  adp('ADP'),
  ch('CH'),
  partner('PARTENAIRE'),
  unknown('');

  const PaymentMethod(this.api);

  final String api;

  static PaymentMethod fromApi(String? v) =>
      values.firstWhere((e) => e.api == v, orElse: () => unknown);
}

/// Transaction and sale nature (docs/api.md §7.4).
enum TransactionNature {
  /// A purchase.
  subscription('SUBSCRIPTION'),
  renewal('RENEWAL'),

  /// Time over the free period.
  consumption('CONSUMPTION'),

  /// A discount, for instance loyalty points (`direction: CREDIT`).
  consumptionReduction('CONSUMPTION_REDUCTION'),
  unknown('');

  const TransactionNature(this.api);

  final String api;

  static TransactionNature fromApi(String? v) =>
      values.firstWhere((e) => e.api == v, orElse: () => unknown);
}

/// Transaction status, and sale status filter (docs/api.md §7.4).
enum PaymentStatus {
  paid('PAID'),
  toInvoice('TO_INVOICE'),
  toControl('TO_CONTROL'),
  unknown('');

  const PaymentStatus(this.api);

  final String api;

  static PaymentStatus fromApi(String? v) =>
      values.firstWhere((e) => e.api == v, orElse: () => unknown);
}

/// A Spring page: `{ content, number, size, totalPages, totalElements,
/// last }` (docs/api.md §3.6: events, rewards history).
final class ApiPage<T> {
  const ApiPage({
    required this.items,
    this.number = 0,
    this.size,
    this.totalPages,
    this.totalElements,
    this.isLast = true,
  });

  /// Reads a Spring page. A bare array is accepted as a single last page.
  factory ApiPage.fromJson(Object? json, T Function(Json json) item, String what) {
    if (json == null || json is List) {
      return ApiPage(items: parseList(json, item, what));
    }
    final page = requireObject(json, what);
    final number = page.integer('number') ?? 0;
    final totalPages = page.integer('totalPages');
    return ApiPage(
      items: parseList(page['content'], item, what),
      number: number,
      size: page.integer('size'),
      totalPages: totalPages,
      totalElements: page.integer('totalElements'),
      isLast: page.boolean('last') ?? (totalPages == null || number + 1 >= totalPages),
    );
  }

  final List<T> items;

  /// Zero-based page index.
  final int number;
  final int? size;
  final int? totalPages;
  final int? totalElements;
  final bool isLast;
}

/// Parses a JSON array into models. An item that is not an object, or whose
/// `fromJson` throws, is skipped and logged; `null` reads as an empty list.
/// Throws [FormatException] when [json] is neither a list nor null.
List<T> parseList<T>(Object? json, T Function(Json json) item, String what) {
  if (json == null) return <T>[];
  if (json is! List) throw FormatException('$what: expected a JSON array');
  final out = <T>[];
  for (var i = 0; i < json.length; i++) {
    final e = json[i];
    if (e is! Map) {
      log.w('parse', 'skipped $what item: not an object', data: {'index': i});
      continue;
    }
    try {
      out.add(item(e.cast<String, Object?>()));
    } catch (err, st) {
      log.w('parse', 'skipped $what item', data: {'index': i}, error: err, stack: st);
    }
  }
  return out;
}

/// The JSON object at the top of a response, or a [FormatException].
Json requireObject(Object? json, String what) {
  if (json is Map) return json.cast<String, Object?>();
  throw FormatException('$what: expected a JSON object');
}

extension JsonRequired on Json {
  /// A field without which the record means nothing (its id). Throws so that
  /// [parseList] skips the item.
  String requiredStr(String key) {
    final v = str(key);
    if (v == null || v.isEmpty) throw FormatException('missing "$key"');
    return v;
  }

  int requiredInt(String key) {
    final v = integer(key);
    if (v == null) throw FormatException('missing "$key"');
    return v;
  }

  /// A calendar date (`yyyy-MM-dd`) as UTC midnight, or a full timestamp.
  DateTime? day(String key) => parseApiDay(this[key]);

  /// Integers of an array that may mix numbers and numeric strings.
  List<int> ints(String key) {
    final v = this[key];
    if (v is! List) return const [];
    return [
      for (final e in v)
        if (asInt(e) case final int n) n,
    ];
  }
}

final _dayOnly = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

/// Like [parseApiDate], but reads a bare `yyyy-MM-dd` as UTC midnight of
/// that day instead of local midnight (some reward movements and validity
/// dates carry no time, docs/api.md §3.3).
DateTime? parseApiDay(Object? v) {
  if (v is String) {
    final m = _dayOnly.firstMatch(v.trim());
    if (m != null) {
      return DateTime.utc(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!));
    }
  }
  return parseApiDate(v);
}

String _two(int n) => n.toString().padLeft(2, '0');
String _four(int n) => n.toString().padLeft(4, '0');

String _dateTime(DateTime t) =>
    '${_four(t.year)}-${_two(t.month)}-${_two(t.day)}'
    'T${_two(t.hour)}:${_two(t.minute)}:${_two(t.second)}';

/// `2026-03-01T23:00:00`: UTC, no zone, no fraction, the form the API reads
/// (docs/api.md §3.3, stats bounds §5.7).
String formatApiDateTime(DateTime t) => _dateTime(t.toUtc());

/// The same form in the device's local time, where the official app sends
/// local wall time (`saleDateAfter` §3.3, quote `subscriptionStart` §6.5).
String formatLocalDateTime(DateTime t) => _dateTime(t.toLocal());

/// `yyyy-MM-dd` from the date fields of [t], without any zone conversion.
String formatApiDay(DateTime t) => '${_four(t.year)}-${_two(t.month)}-${_two(t.day)}';
