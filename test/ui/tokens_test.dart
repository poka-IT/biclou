import 'package:biclou/ui/theme/tokens.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// WCAG 2 contrast ratio of two opaque colours.
double contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (la > lb ? la + 0.05 : lb + 0.05) / (la > lb ? lb + 0.05 : la + 0.05);
}

void main() {
  for (final (name, s) in [('dark', PaletteScheme.dark), ('light', PaletteScheme.light)]) {
    group('$name scheme', () {
      test('every text colour reads at AA (4.5:1) on backgrounds, sheets and cards', () {
        final texts = {
          'text': s.text,
          'text2': s.text2,
          'muted': s.muted,
          'brick': s.brick,
          'brickLight': s.brickLight,
          'mechanical': s.mechanical,
          'electric': s.electric,
          'docks': s.docks,
          'success': s.success,
          'danger': s.danger,
          'friend': s.friend,
          'book': s.book,
        };
        final grounds = {'background': s.background, 'sheet': s.sheet, 'card': s.card};
        for (final t in texts.entries) {
          for (final g in grounds.entries) {
            expect(
              contrast(t.value, g.value),
              greaterThanOrEqualTo(4.5),
              reason: '${t.key} on ${g.key}',
            );
          }
        }
      });

      test('inks read at AA on their fills', () {
        expect(contrast(s.ink, s.brick), greaterThanOrEqualTo(4.5));
        expect(contrast(s.electricInk, s.electric), greaterThanOrEqualTo(4.5));
        expect(contrast(s.friendInk, s.friend), greaterThanOrEqualTo(4.5));
        expect(contrast(s.bookInk, s.book), greaterThanOrEqualTo(4.5));
        expect(contrast(s.background, s.docks), greaterThanOrEqualTo(4.5), reason: 'arrival pin');
        expect(contrast(s.background, s.text), greaterThanOrEqualTo(4.5), reason: 'filter pill');
      });

      test('state chips read at AA', () {
        for (final (fg, bg) in [
          (s.success, s.chipSuccess),
          (s.electric, s.chipWarning),
          (s.danger, s.chipDanger),
          (s.brickLight, s.chipBrick),
          (s.docks, s.chipInfo),
          (s.text2, s.relief),
        ]) {
          expect(contrast(fg, bg), greaterThanOrEqualTo(4.5), reason: '$fg on $bg');
        }
      });

      test('the brightness matches the backgrounds', () {
        expect(
          s.brightness == Brightness.dark,
          s.background.computeLuminance() < s.text.computeLuminance(),
        );
      });
    });
  }
}
