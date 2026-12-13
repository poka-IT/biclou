import 'package:biclou/app/bootstrap.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the console never shows the key of a failed tile', () {
    // flutter_map prints a failed tile's error, URL and CARTO key included,
    // through debugPrint, which reaches logcat in a release build too.
    final lines = <String?>[];
    final saved = debugPrint;
    addTearDown(() => debugPrint = saved);
    debugPrint = (message, {wrapWidth}) => lines.add(message);

    redactConsole();
    debugPrint(
      'ClientException with SocketException: Failed host lookup, '
      'uri=https://basemaps.cartocdn.com/rastertiles/voyager_nolabels/15/1/2@2x.png?key=abc123',
    );
    debugPrint(null);

    expect(lines.first, contains('@2x.png?key=<redacted>'));
    expect(lines.first, isNot(contains('abc123')));
    expect(lines.last, isNull);
  });
}
