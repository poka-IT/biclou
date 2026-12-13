import '../core/json.dart';
import '../core/log/log.dart';

/// Lines the diagnostics screen lists.
const diagnosticLines = 200;

final _ref = RegExp(r'^[A-Za-z0-9]{6}$');

/// Whether [query] has the shape of a failure reference (`7HE3ZX`).
bool looksLikeRef(String query) => _ref.hasMatch(query.trim());

/// The log lines to show, newest first. Without a query, the last
/// [limit] lines. A query shaped like a reference ([looksLikeRef]) finds
/// the lines carrying that reference anywhere in memory, plus any line
/// whose text holds it; any other query matches tag, message or error,
/// case ignored.
List<LogEntry> recentLog(List<LogEntry> entries, {String query = '', int limit = diagnosticLines}) {
  final q = query.trim().toLowerCase();
  final out = <LogEntry>[];
  for (final e in entries.reversed) {
    if (out.length >= limit) break;
    if (q.isEmpty || _matches(e, q)) out.add(e);
  }
  return out;
}

bool _matches(LogEntry e, String q) =>
    e.ref?.toLowerCase() == q ||
    e.tag.toLowerCase().contains(q) ||
    e.msg.toLowerCase().contains(q) ||
    (e.error?.toLowerCase().contains(q) ?? false);

/// The crash report left by the previous run (`last_crash.json`,
/// docs/diagnostics.md), as the screen shows it.
final class CrashSummary {
  const CrashSummary({
    this.time,
    this.tag,
    this.message,
    this.error,
    this.session,
    this.ref,
    this.recentLines = 0,
  });

  final DateTime? time;
  final String? tag;
  final String? message;
  final String? error;
  final String? session;
  final String? ref;

  /// Lines saved with the crash.
  final int recentLines;
}

CrashSummary? crashSummary(Map<String, Object?>? report) {
  final entry = report?['entry'];
  if (report == null || entry is! Map) return null;
  final e = entry.cast<String, Object?>();
  final recent = report['recent'];
  return CrashSummary(
    time: parseApiDate(e['t']),
    tag: e.str('tag'),
    message: e.str('msg'),
    error: e.str('err'),
    session: report.str('session'),
    ref: e.str('ref'),
    recentLines: recent is List ? recent.length : 0,
  );
}

/// The header of the shared diagnostic bundle (`AppLog.exportBundle`):
/// build, device, city, whether a session is open there, the names of the
/// signed-in cities, and the log session that ties the lines to this run.
/// No token, e-mail nor account id.
Map<String, Object?> diagnosticHeader({
  required String appVersion,
  required String buildNumber,
  required Map<String, Object?> device,
  required String? city,
  required String logSession,
  required bool signedIn,
  String? accountContract,
  Iterable<String> signedInCities = const [],
  bool previousCrash = false,
  required DateTime now,
}) => {
  'app': 'Biclou',
  'version': appVersion,
  'build': buildNumber,
  'device': device,
  'city': city,
  'logSession': logSession,
  'signedIn': signedIn,
  if (signedIn && accountContract != null) 'accountContract': accountContract,
  if (signedInCities.isNotEmpty) 'signedInCities': signedInCities.toList()..sort(),
  'previousCrash': previousCrash,
  'exportedAt': now.toUtc().toIso8601String(),
};
