import 'package:flutter/services.dart';

/// Loads the app's fonts (Inter, Bricolage Grotesque) into the test engine,
/// so that a layout test measures text as a phone does. Without them every
/// glyph is a square one em wide, and a line that fits on a phone wraps in
/// the test. Call once, from `setUpAll`.
Future<void> loadAppFonts() async {
  const families = {
    'Inter': ['Inter-400', 'Inter-500', 'Inter-600', 'Inter-700'],
    'BricolageGrotesque': [
      'BricolageGrotesque-600',
      'BricolageGrotesque-700',
      'BricolageGrotesque-800',
    ],
  };
  for (final MapEntry(key: family, value: files) in families.entries) {
    final loader = FontLoader(family);
    for (final f in files) {
      loader.addFont(rootBundle.load('assets/fonts/$f.ttf'));
    }
    await loader.load();
  }
}
