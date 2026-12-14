import 'dart:convert';

import 'package:biclou/ui/widgets/http_image.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  // A 1 x 1 transparent PNG.
  final png = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
  );
  final url = Uri.parse('https://example.org/news/picture.png');

  Future<void> load(WidgetTester tester, Widget image) async {
    await tester.runAsync(() async {
      await tester.pumpWidget(Directionality(textDirection: TextDirection.ltr, child: image));
      // The decoding runs in the engine, outside the fake clock.
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pump();
  }

  testWidgets('fetches the picture with the client it is given', (tester) async {
    final asked = <Uri>[];
    final client = MockClient((r) async {
      asked.add(r.url);
      return http.Response.bytes(png, 200);
    });
    await load(tester, Image(image: HttpImage(url, client)));
    expect(asked, [url]);
    expect(tester.widget<RawImage>(find.byType(RawImage)).image, isNotNull);
  });

  testWidgets('a status other than 200 is an error, and the picture is asked again later', (
    tester,
  ) async {
    var calls = 0;
    final client = MockClient((_) async {
      calls++;
      return http.Response('', 404);
    });
    Widget image() =>
        Image(image: HttpImage(url, client), errorBuilder: (_, _, _) => const Text('no picture'));
    await load(tester, image());
    expect(find.text('no picture'), findsOneWidget);
    await load(tester, const SizedBox());
    await load(tester, image());
    expect(calls, 2, reason: 'a failed picture leaves the image cache');
  });

  test('two pictures are the same key when the address and the client are', () {
    final client = MockClient((_) async => http.Response('', 200));
    expect(HttpImage(url, client), HttpImage(Uri.parse(url.toString()), client));
    expect(
      HttpImage(url, client),
      isNot(HttpImage(url, MockClient((_) async => http.Response('', 200)))),
    );
  });
}
