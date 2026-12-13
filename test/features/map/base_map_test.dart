import 'package:biclou/features/map/base_map.dart';
import 'package:biclou/l10n/generated/app_localizations.dart';
import 'package:biclou/state/environment.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fakes.dart';

void main() {
  Future<(List<Widget>, String)> layersWith(
    WidgetTester tester,
    String? key, {
    Brightness brightness = Brightness.dark,
  }) async {
    final base = testEnvironment();
    final env = AppEnvironment(
      supportDir: base.supportDir,
      cacheDir: base.cacheDir,
      logDir: base.logDir,
      appVersion: base.appVersion,
      buildNumber: base.buildNumber,
      userAgent: base.userAgent,
      device: base.device,
      cartoKey: key,
    );
    late List<Widget> layers;
    late String credit;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appEnvironmentProvider.overrideWithValue(env)],
        child: MaterialApp(
          theme: ThemeData(brightness: brightness),
          localizationsDelegates: L10n.localizationsDelegates,
          supportedLocales: L10n.supportedLocales,
          home: Consumer(
            builder: (context, ref, _) {
              layers = baseMapLayers(context, ref);
              credit = baseMapCredit(L10n.of(context), ref);
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    return (layers, credit);
  }

  /// The tile layers, and whether each one is recoloured for the night.
  List<(TileLayer, bool)> tilesOf(List<Widget> layers) => [
    for (final l in layers)
      l is ColorFiltered
          ? (l.child! as TileLayer, l.colorFilter == nightFilter)
          : (l as TileLayer, false),
  ];

  testWidgets('without a key: Esri dark grey and its labels, recoloured, up to zoom 16', (
    tester,
  ) async {
    final (layers, credit) = await layersWith(tester, null);
    final tiles = tilesOf(layers);
    expect(tiles.map((t) => t.$1.urlTemplate), [
      contains('World_Dark_Gray_Base'),
      contains('World_Dark_Gray_Reference'),
    ]);
    expect(tiles.map((t) => t.$2), [true, true]);
    expect(tiles.map((t) => t.$1.maxNativeZoom), [16, 16]);
    expect(credit, contains('Esri'));
  });

  testWidgets('without a key, light theme: Esri light grey, as served', (tester) async {
    final (layers, credit) = await layersWith(tester, null, brightness: Brightness.light);
    final tiles = tilesOf(layers);
    expect(tiles.map((t) => t.$1.urlTemplate), [
      contains('World_Light_Gray_Base'),
      contains('World_Light_Gray_Reference'),
    ]);
    expect(tiles.map((t) => t.$2), [false, false]);
    expect(tiles.map((t) => t.$1.maxNativeZoom), [16, 16]);
    expect(credit, contains('Esri'));
  });

  testWidgets('with a key: CARTO dark_all recoloured, the key in every tile URL', (tester) async {
    final (layers, credit) = await layersWith(tester, 'k-123');
    final (tile, night) = tilesOf(layers).single;
    expect(night, isTrue);
    expect(tile.urlTemplate, contains('basemaps.cartocdn.com/rastertiles/dark_all/'));
    expect(tile.urlTemplate, contains('key={key}'));
    expect(tile.additionalOptions, {'key': 'k-123'});
    expect(credit, '© OpenStreetMap © CARTO');
  });

  testWidgets('with a key, light theme: CARTO Voyager, as served', (tester) async {
    final (layers, credit) = await layersWith(tester, 'k-123', brightness: Brightness.light);
    final (tile, night) = tilesOf(layers).single;
    expect(night, isFalse);
    expect(tile.urlTemplate, contains('basemaps.cartocdn.com/rastertiles/voyager/'));
    expect(tile.additionalOptions, {'key': 'k-123'});
    expect(tile.maxNativeZoom, 18);
    expect(credit, '© OpenStreetMap © CARTO');
  });

  testWidgets('with a key: up to zoom 18, retina tiles served by CARTO', (tester) async {
    // CARTO answers 403 "raster tiles are available up to zoom 18" beyond,
    // and serves 512 px tiles under `@2x` (measured 2026-12-12).
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.resetDevicePixelRatio);
    final (layers, _) = await layersWith(tester, 'k-123');
    final (tile, _) = tilesOf(layers).single;
    expect(tile.maxNativeZoom, 18);
    expect(tile.resolvedRetinaMode, RetinaMode.server);
  });

  group('duotone matrix', () {
    const low = Color(0xFF102030);
    const high = Color(0xFFE0F0FF);

    /// Applies a 4 × 5 colour matrix to an RGB pixel in 0..255.
    List<double> apply(List<double> m, List<double> rgb) => [
      for (var c = 0; c < 3; c++)
        m[c * 5] * rgb[0] + m[c * 5 + 1] * rgb[1] + m[c * 5 + 2] * rgb[2] + m[c * 5 + 4],
    ];

    List<double> rgb(Color c) => [c.r * 255, c.g * 255, c.b * 255];

    test('black becomes the low colour, white the high one, alpha untouched', () {
      final m = duotoneMatrix(low, high, chroma: 1.5);
      for (final (from, to) in [
        ([0.0, 0.0, 0.0], low),
        ([255.0, 255.0, 255.0], high),
      ]) {
        final out = apply(m, from);
        for (var c = 0; c < 3; c++) {
          expect(out[c], closeTo(rgb(to)[c], 0.01));
        }
      }
      expect(m.sublist(15), [0, 0, 0, 1, 0]);
      expect([m[3], m[8], m[13]], [0, 0, 0], reason: 'alpha does not tint');
    });

    test('a grey lands between the two; chroma only moves coloured pixels', () {
      final grey = apply(duotoneMatrix(low, high, chroma: 1.5), [128, 128, 128]);
      final plain = apply(duotoneMatrix(low, high), [128, 128, 128]);
      for (var c = 0; c < 3; c++) {
        expect(grey[c], closeTo(plain[c], 0.01));
        expect(grey[c], inExclusiveRange(rgb(low)[c], rgb(high)[c]));
      }
      final blue = [60.0, 70.0, 110.0];
      final boosted = apply(duotoneMatrix(low, high, chroma: 1.5), blue);
      final flat = apply(duotoneMatrix(low, high), blue);
      expect(boosted[2] - boosted[0], greaterThan(flat[2] - flat[0]));
    });
  });
}
