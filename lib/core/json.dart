/// Tolerant JSON reading for the Cyclocity API.
///
/// The API strips fields from old records, mixes numbers and numeric strings
/// (`geoPosition.latitude` is a string, `location.latitude` a number) and
/// sends UTC dates without a zone designator. Every model parses through
/// these helpers so that a missing or oddly typed field degrades to `null`
/// instead of throwing in the middle of a list.
library;

typedef Json = Map<String, Object?>;

extension JsonRead on Json {
  String? str(String key) {
    final v = this[key];
    if (v == null) return null;
    if (v is String) return v;
    if (v is num || v is bool) return '$v';
    return null;
  }

  int? integer(String key) => asInt(this[key]);

  double? number(String key) => asDouble(this[key]);

  bool? boolean(String key) {
    final v = this[key];
    if (v is bool) return v;
    if (v is String) {
      if (v == 'true') return true;
      if (v == 'false') return false;
    }
    if (v is num) return v != 0;
    return null;
  }

  /// A date sent by the API. Naive timestamps are UTC (see docs/api.md §3.3).
  DateTime? date(String key) => parseApiDate(this[key]);

  Json? obj(String key) {
    final v = this[key];
    return v is Map ? v.cast<String, Object?>() : null;
  }

  List<Json> objs(String key) => asJsonList(this[key]);

  List<String> strs(String key) {
    final v = this[key];
    if (v is! List) return const [];
    return [
      for (final e in v)
        if (e != null) '$e',
    ];
  }

  /// Reads a nested path such as `['availabilities', 'main', 'stands']`.
  Object? at(List<String> path) {
    Object? cur = this;
    for (final k in path) {
      if (cur is! Map) return null;
      cur = cur[k];
    }
    return cur;
  }
}

int? asInt(Object? v) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v) ?? double.tryParse(v)?.toInt();
  return null;
}

double? asDouble(Object? v) {
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v);
  return null;
}

List<Json> asJsonList(Object? v) {
  if (v is! List) return const [];
  return [
    for (final e in v)
      if (e is Map) e.cast<String, Object?>(),
  ];
}

final _zoned = RegExp(r'(Z|[+-]\d{2}:?\d{2})$');

/// Parses an API timestamp. `2026-12-12T08:25:52.548173` (no zone) is UTC.
/// Accepts epoch milliseconds too. Returns a UTC [DateTime].
DateTime? parseApiDate(Object? v) {
  if (v == null) return null;
  if (v is int) return DateTime.fromMillisecondsSinceEpoch(v, isUtc: true);
  if (v is! String || v.isEmpty) return null;
  var s = v.trim();
  // Dart parses at most 6 fractional digits; the API sometimes sends 9.
  s = s.replaceFirstMapped(RegExp(r'\.(\d{6})\d+'), (m) => '.${m[1]}');
  if (!_zoned.hasMatch(s) && s.contains('T')) s = '${s}Z';
  return DateTime.tryParse(s)?.toUtc();
}
