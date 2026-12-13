import 'package:biclou/data/account/models/content.dart';
import 'package:biclou/domain/closings.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/builders.dart';

ContractEvent _event(
  String id, {
  DateTime? start,
  DateTime? end,
  bool high = false,
  List<EventStation> stations = const [],
  EventType type = EventType.closing,
}) => ContractEvent(
  id: id,
  type: type,
  startDate: start,
  endDate: end,
  highPriority: high,
  stations: stations,
);

void main() {
  final now = DateTime.utc(2026, 3, 10, 12);
  final day = const Duration(days: 1);

  group('sortClosings', () {
    test('active ones first, urgent then newest; upcoming by start; past ones dropped', () {
      final c = sortClosings(
        events: [
          _event('past', start: now.subtract(day * 10), end: now.subtract(day)),
          _event('old', start: now.subtract(day * 5), end: now.add(day)),
          _event('new', start: now.subtract(day), end: now.add(day * 3)),
          _event('urgent', start: now.subtract(day * 20), high: true),
          _event('later', start: now.add(day * 9)),
          _event('soon', start: now.add(day * 2), end: now.add(day * 4)),
          _event('always'),
        ],
        stations: const [],
        now: now,
      );
      expect(c.active.map((e) => e.event.id), ['urgent', 'new', 'old', 'always']);
      expect(c.upcoming.map((e) => e.event.id), ['soon', 'later']);
      expect(c.isEmpty, isFalse);
    });

    test('station names: the live name, else the label made readable, else the code', () {
      final c = sortClosings(
        events: [
          _event(
            'e',
            start: now.subtract(day),
            stations: const [
              EventStation(code: '2', label: '00002 - IGNORED LABEL'),
              EventStation(code: '45', label: '45 - PLACE DE LA DAURADE'),
              EventStation(code: 'STATION-X'),
              EventStation(code: '2'),
            ],
          ),
        ],
        stations: [station(2)],
        now: now,
      );
      expect(c.active.single.stations, ['Station 2', 'Place de la Daurade', 'STATION-X']);
    });

    test('nothing at all is empty', () {
      expect(sortClosings(events: const [], stations: const [], now: now).isEmpty, isTrue);
    });
  });

  test('activeClosingCount counts the closings in force', () {
    final events = [
      _event('a', start: now.subtract(day)),
      _event('b', start: now.subtract(day), end: now.subtract(const Duration(minutes: 1))),
      _event('c', start: now.add(day)),
      _event('d', start: now.subtract(day), type: EventType.unknown),
      _event('e'),
    ];
    expect(activeClosingCount(events, now), 2);
  });

  group('plainText', () {
    test('strips tags and entities, keeps paragraphs as lines', () {
      expect(
        plainText(
          '<p>La station <b>Capitole</b> est fermée&nbsp;!</p><p>Merci&#8239;de votre   patience.</p>',
        ),
        'La station Capitole est fermée !\nMerci de votre patience.',
      );
    });

    test('line breaks become new lines, blank results are null', () {
      expect(plainText('Un<br>Deux<br/>Trois'), 'Un\nDeux\nTrois');
      expect(plainText('  <p> </p> '), isNull);
      expect(plainText(null), isNull);
    });
  });
}
