import 'package:biclou/ui/widgets/swipe_confirm.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Widget track(String label, {double width = 360}) => MaterialApp(
    home: Scaffold(
      body: Center(
        child: SizedBox(
          width: width,
          child: SwipeToConfirm(label: label, onConfirmed: () {}),
        ),
      ),
    ),
  );

  testWidgets('a label longer than the track stays inside it, clear of the knob', (tester) async {
    // The friend's unlock label, cut on the left of a 411 dp phone.
    const label = "Glissez pour libérer le vélo de l'ami";
    await tester.pumpWidget(track(label));

    expect(tester.takeException(), isNull);
    final trackRect = tester.getRect(find.byType(SwipeToConfirm));
    final text = tester.getRect(find.text(label));
    const knobRight = 4 + 60;
    expect(text.left, greaterThanOrEqualTo(trackRect.left + knobRight));
    expect(text.right, lessThanOrEqualTo(trackRect.right));
  });

  testWidgets('a short label keeps its size', (tester) async {
    await tester.pumpWidget(track('Glisser'));

    final text = tester.getRect(find.text('Glisser'));
    final style = tester.widget<Text>(find.text('Glisser')).style!;
    expect(text.height, closeTo(style.fontSize! * (style.height ?? 1), 0.5));
  });
}
