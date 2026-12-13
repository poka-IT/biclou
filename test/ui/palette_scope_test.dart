import 'package:biclou/ui/theme/palette_scope.dart';
import 'package:biclou/ui/theme/tokens.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Reads a token in build, with no dependency that would rebuild it.
class _Swatch extends StatelessWidget {
  const _Swatch();

  @override
  Widget build(BuildContext context) => ColoredBox(color: Palette.card);
}

/// Counts its own taps: its state must survive a change of theme.
class _Counter extends StatefulWidget {
  const _Counter();

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  int taps = 0;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () => setState(() => taps++),
    child: Text('$taps', textDirection: TextDirection.ltr, style: TextStyles.body),
  );
}

void main() {
  tearDown(() => Palette.use(PaletteScheme.dark));

  Widget app(PaletteScheme scheme) => PaletteScope(
    scheme: scheme,
    builder: (_) => const Column(children: [_Swatch(), _Counter()]),
  );

  Color swatch(WidgetTester tester) => tester.widget<ColoredBox>(find.byType(ColoredBox)).color;

  testWidgets('a change of scheme rebuilds the whole subtree and keeps its state', (tester) async {
    await tester.pumpWidget(app(PaletteScheme.dark));
    expect(swatch(tester), PaletteScheme.dark.card);
    await tester.tap(find.byType(_Counter));
    await tester.pump();

    await tester.pumpWidget(app(PaletteScheme.light));
    expect(Palette.isDark, isFalse);
    expect(swatch(tester), PaletteScheme.light.card, reason: 'a const widget rebuilt');
    expect(find.text('1'), findsOneWidget, reason: 'state kept');
    expect(tester.widget<Text>(find.text('1')).style?.color, PaletteScheme.light.text);

    await tester.pumpWidget(app(PaletteScheme.dark));
    expect(swatch(tester), PaletteScheme.dark.card);
  });
}
