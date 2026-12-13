import 'package:biclou/domain/appearance.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('the theme in use', () {
    test('follows the system by default', () {
      expect(darkThemeFor(ThemeChoice.system, systemDark: true), isTrue);
      expect(darkThemeFor(ThemeChoice.system, systemDark: false), isFalse);
    });

    test('an explicit choice wins over the system', () {
      expect(darkThemeFor(ThemeChoice.light, systemDark: true), isFalse);
      expect(darkThemeFor(ThemeChoice.dark, systemDark: false), isTrue);
    });
  });

  group('stored choice', () {
    test('reads back what it wrote', () {
      for (final c in ThemeChoice.values) {
        expect(ThemeChoice.parse(c.name), c);
      }
    });

    test('nothing stored, or an unknown value, follows the system', () {
      expect(ThemeChoice.parse(null), ThemeChoice.system);
      expect(ThemeChoice.parse('sepia'), ThemeChoice.system);
    });
  });
}
