import 'package:biclou/core/json.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('asInt', () {
    test('reads ints, truncates doubles and parses numeric strings', () {
      expect(asInt(42), 42);
      expect(asInt(42.9), 42);
      expect(asInt('17'), 17);
      expect(asInt('17.8'), 17);
      expect(asInt('-3'), -3);
    });

    test('answers null for anything else', () {
      expect(asInt(null), isNull);
      expect(asInt(''), isNull);
      expect(asInt('abc'), isNull);
      expect(asInt(true), isNull);
      expect(asInt(const [1]), isNull);
    });
  });

  group('asDouble', () {
    test('reads numbers and numeric strings (geoPosition sends strings)', () {
      expect(asDouble(1), 1.0);
      expect(asDouble(43.604652), 43.604652);
      expect(asDouble('43.604652'), 43.604652);
    });

    test('answers null for anything else', () {
      expect(asDouble(null), isNull);
      expect(asDouble('north'), isNull);
      expect(asDouble(false), isNull);
    });
  });

  group('asJsonList', () {
    test('keeps the maps of a list and drops the rest', () {
      final list = asJsonList([
        {'a': 1},
        'x',
        null,
        3,
        {'b': 2},
      ]);
      expect(list, [
        {'a': 1},
        {'b': 2},
      ]);
    });

    test('answers an empty list for a non-list', () {
      expect(asJsonList(null), isEmpty);
      expect(asJsonList({'a': 1}), isEmpty);
      expect(asJsonList('[]'), isEmpty);
    });
  });

  group('parseApiDate', () {
    test('reads a naive timestamp as UTC', () {
      final d = parseApiDate('2026-03-02T09:32:14');
      expect(d, DateTime.utc(2026, 3, 2, 9, 32, 14));
      expect(d!.isUtc, isTrue);
    });

    test('keeps six fraction digits', () {
      expect(
        parseApiDate('2026-12-12T08:25:52.548173'),
        DateTime.utc(2026, 12, 12, 8, 25, 52, 548, 173),
      );
    });

    test('truncates more than six fraction digits (the API sends nine)', () {
      expect(
        parseApiDate('2026-12-12T09:18:15.248790277'),
        DateTime.utc(2026, 12, 12, 9, 18, 15, 248, 790),
      );
    });

    test('honours an explicit zone and converts it to UTC', () {
      expect(parseApiDate('2026-12-12T08:29:52.63Z'), DateTime.utc(2026, 12, 12, 8, 29, 52, 630));
      expect(parseApiDate('2026-12-12T10:00:00+02:00'), DateTime.utc(2026, 12, 12, 8));
      expect(parseApiDate('2026-12-12T10:00:00+0100'), DateTime.utc(2026, 12, 12, 9));
      expect(parseApiDate('2026-12-12T10:00:00+00:00')!.isUtc, isTrue);
    });

    test('reads epoch milliseconds', () {
      final d = parseApiDate(1765528000000);
      expect(d, DateTime.fromMillisecondsSinceEpoch(1765528000000, isUtc: true));
      expect(d!.isUtc, isTrue);
    });

    test('reads a date without time', () {
      expect(parseApiDate('1990-05-17')!.year, 1990);
      expect(parseApiDate('1990-05-17')!.isUtc, isTrue);
    });

    test('trims surrounding whitespace', () {
      expect(parseApiDate(' 2026-03-02T09:32:14 '), DateTime.utc(2026, 3, 2, 9, 32, 14));
    });

    test('answers null for nothing, garbage or another type', () {
      expect(parseApiDate(null), isNull);
      expect(parseApiDate(''), isNull);
      expect(parseApiDate('tomorrow'), isNull);
      expect(parseApiDate(12.5), isNull);
      expect(parseApiDate(const {'date': '2026-01-01'}), isNull);
    });
  });

  group('JsonRead', () {
    const Json json = {
      's': 'text',
      'n': 12,
      'd': 1.5,
      'ns': '12',
      'b': true,
      'bs': 'false',
      'bn': 0,
      'date': '2026-03-02T09:32:14',
      'obj': {'k': 'v'},
      'list': [
        {'a': 1},
        'skip',
      ],
      'strs': ['a', 1, null, true],
      'nested': {
        'availabilities': {
          'main': {'stands': 7},
        },
      },
    };

    test('str reads strings and stringifies numbers and booleans', () {
      expect(json.str('s'), 'text');
      expect(json.str('n'), '12');
      expect(json.str('b'), 'true');
      expect(json.str('obj'), isNull);
      expect(json.str('missing'), isNull);
    });

    test('integer and number accept numeric strings', () {
      expect(json.integer('n'), 12);
      expect(json.integer('ns'), 12);
      expect(json.number('d'), 1.5);
      expect(json.number('ns'), 12.0);
      expect(json.integer('s'), isNull);
    });

    test('boolean accepts booleans, "true"/"false" and numbers', () {
      expect(json.boolean('b'), isTrue);
      expect(json.boolean('bs'), isFalse);
      expect(json.boolean('bn'), isFalse);
      expect(json.boolean('n'), isTrue);
      expect(json.boolean('s'), isNull);
      expect(json.boolean('missing'), isNull);
    });

    test('date goes through parseApiDate', () {
      expect(json.date('date'), DateTime.utc(2026, 3, 2, 9, 32, 14));
      expect(json.date('s'), isNull);
    });

    test('obj, objs and strs degrade to null or empty on the wrong type', () {
      expect(json.obj('obj'), {'k': 'v'});
      expect(json.obj('s'), isNull);
      expect(json.objs('list'), [
        {'a': 1},
      ]);
      expect(json.objs('obj'), isEmpty);
      expect(json.strs('strs'), ['a', '1', 'true']);
      expect(json.strs('s'), isEmpty);
    });

    test('at walks a nested path', () {
      expect(json.at(['nested', 'availabilities', 'main', 'stands']), 7);
      expect(json.at(['nested', 'missing', 'stands']), isNull);
      expect(json.at(['s', 'deeper']), isNull);
      expect(json.at(const []), same(json));
    });
  });
}
