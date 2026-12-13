import 'package:collection/collection.dart';
import 'package:html/parser.dart' as html;

import '../data/account/models/content.dart';
import '../data/stations/station.dart';
import '../data/stations/station_names.dart';

/// A station event with the names of the stations it concerns.
final class Closing {
  const Closing(this.event, this.stations);

  final ContractEvent event;

  /// Readable station names, in the event's order, without duplicates.
  final List<String> stations;
}

/// The station events worth showing, in reading order.
final class Closings {
  const Closings({required this.active, required this.upcoming});

  /// In force now: high priority first, then the newest.
  final List<Closing> active;

  /// Announced, not started yet: soonest first.
  final List<Closing> upcoming;

  bool get isEmpty => active.isEmpty && upcoming.isEmpty;
}

/// Sorts [events] for the news screen at [now]; finished ones are dropped.
/// Station names come from [stations] (the map's names), else from the
/// event's label made readable, else its code.
Closings sortClosings({
  required Iterable<ContractEvent> events,
  required Iterable<Station> stations,
  required DateTime now,
}) {
  final names = {for (final s in stations) s.number: s.name};
  Closing closing(ContractEvent e) {
    final seen = <String>{};
    final list = <String>[];
    for (final s in e.stations) {
      final label = s.label?.trim();
      final name =
          names[s.number] ??
          (label == null || label.isEmpty ? s.code.trim() : prettyStationName(label));
      if (name.isNotEmpty && seen.add(name)) list.add(name);
    }
    return Closing(e, list);
  }

  final epoch = DateTime.utc(0);
  final active = events.where((e) => e.isActiveAt(now)).sorted((a, b) {
    if (a.highPriority != b.highPriority) return a.highPriority ? -1 : 1;
    return (b.startDate ?? epoch).compareTo(a.startDate ?? epoch);
  });
  final upcoming = events
      .where((e) => e.startDate != null && e.startDate!.isAfter(now))
      .sortedBy((e) => e.startDate!);
  return Closings(active: active.map(closing).toList(), upcoming: upcoming.map(closing).toList());
}

/// Station closings in force at [now], for the badge on the map's bell.
int activeClosingCount(Iterable<ContractEvent> events, DateTime now) =>
    events.where((e) => e.type == EventType.closing && e.isActiveAt(now)).length;

final _breaks = RegExp(r'<br\s*/?>|</(?:p|div|li|h[1-6])>', caseSensitive: false);
final _spaces = RegExp(r'\s+');

/// The text of an HTML snippet (news descriptions): tags and entities
/// resolved, paragraphs and line breaks as new lines, spaces collapsed.
/// Null when nothing readable is left.
String? plainText(String? source) {
  if (source == null) return null;
  final text = html.parseFragment(source.replaceAll(_breaks, '\n')).text ?? '';
  final lines = [
    for (final line in text.split('\n'))
      if (line.replaceAll(_spaces, ' ').trim() case final l when l.isNotEmpty) l,
  ];
  return lines.isEmpty ? null : lines.join('\n');
}
