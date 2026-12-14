import 'package:biclou/features/map/base_map.dart';
import 'package:biclou/l10n/generated/app_localizations.dart';
import 'package:biclou/state/environment.dart';
import 'package:biclou/ui/theme/tokens.dart';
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
        overrides: [
          appEnvironmentProvider.overrideWithValue(env),
          httpStackProvider.overrideWithValue(HttpStack.io),
        ],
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

  /// The tile layers, and the colour filter each one goes through.
  List<(TileLayer, ColorFilter?)> tilesOf(List<Widget> layers) => [
    for (final l in layers)
      l is ColorFiltered ? (l.child! as TileLayer, l.colorFilter) : (l as TileLayer, null),
  ];

  for (final brightness in Brightness.values) {
    final esri = brightness == Brightness.dark ? 'World_Dark_Gray' : 'World_Light_Gray';

    testWidgets('without a key, ${brightness.name} theme: Esri $esri and its labels, as served', (
      tester,
    ) async {
      final (layers, credit) = await layersWith(tester, null, brightness: brightness);
      final tiles = tilesOf(layers);
      expect(tiles.map((t) => t.$1.urlTemplate), [
        contains('${esri}_Base'),
        contains('${esri}_Reference'),
      ]);
      expect(tiles.map((t) => t.$2), [null, null]);
      expect(tiles.map((t) => t.$1.maxNativeZoom), [16, 16]);
      expect(credit, contains('Esri'));
    });
  }

  testWidgets('with a key, dark theme: Voyager without labels recoloured for the night, '
      'the dark labels brightened above', (tester) async {
    final (layers, credit) = await layersWith(tester, 'k-123');
    final tiles = tilesOf(layers);
    expect(tiles.map((t) => t.$1.urlTemplate), [
      contains('basemaps.cartocdn.com/rastertiles/voyager_nolabels/'),
      contains('basemaps.cartocdn.com/rastertiles/dark_only_labels/'),
    ]);
    expect(tiles.map((t) => t.$2), [nightFilter, nightLabelsFilter]);
    for (final (tile, _) in tiles) {
      expect(tile.urlTemplate, contains('key={key}'));
      expect(tile.additionalOptions, {'key': 'k-123'});
    }
    expect(credit, '© OpenStreetMap © CARTO');
  });

  testWidgets('with a key, light theme: Voyager without labels recoloured for the day, '
      'its labels as served above', (tester) async {
    final (layers, credit) = await layersWith(tester, 'k-123', brightness: Brightness.light);
    final tiles = tilesOf(layers);
    expect(tiles.map((t) => t.$1.urlTemplate), [
      contains('basemaps.cartocdn.com/rastertiles/voyager_nolabels/'),
      contains('basemaps.cartocdn.com/rastertiles/voyager_only_labels/'),
    ]);
    expect(tiles.map((t) => t.$2), [dayFilter, null]);
    for (final (tile, _) in tiles) {
      expect(tile.additionalOptions, {'key': 'k-123'});
    }
    expect(credit, '© OpenStreetMap © CARTO');
  });

  testWidgets('with a key: up to zoom 18, retina tiles served by CARTO', (tester) async {
    // CARTO answers 403 "raster tiles are available up to zoom 18" beyond,
    // and serves 512 px tiles under `@2x` (measured 2026-12-12).
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.resetDevicePixelRatio);
    final (layers, _) = await layersWith(tester, 'k-123');
    for (final (tile, _) in tilesOf(layers)) {
      expect(tile.maxNativeZoom, 18);
      expect(tile.resolvedRetinaMode, RetinaMode.server);
    }
  });

  /// Applies a 4 × 5 colour matrix to an opaque colour, in 0..255.
  List<double> apply(List<double> m, Color c) {
    final rgb = [c.r * 255, c.g * 255, c.b * 255];
    return [
      for (var i = 0; i < 3; i++)
        m[i * 5] * rgb[0] + m[i * 5 + 1] * rgb[1] + m[i * 5 + 2] * rgb[2] + m[i * 5 + 4],
    ];
  }

  List<double> rgb(Color c) => [c.r * 255, c.g * 255, c.b * 255];

  group('colour map matrix', () {
    test('four pairs are matched exactly; alpha is untouched', () {
      const pairs = [
        (Color(0xFFFFFFFF), Color(0xFFF0F0F0)),
        (Color(0xFFF3EADC), Color(0xFFDEDBD5)),
        (Color(0xFFCBE1E4), Color(0xFF9CCBE6)),
        (Color(0xFFE3ECD5), Color(0xFFBEDDA9)),
      ];
      final m = colorMapMatrix(pairs);
      for (final (from, to) in pairs) {
        final out = apply(m, from);
        for (var c = 0; c < 3; c++) {
          expect(out[c], closeTo(rgb(to)[c], 1e-6), reason: '$from channel $c');
        }
      }
      expect([m[3], m[8], m[13]], [0, 0, 0], reason: 'alpha does not tint');
      expect(m.sublist(15), [0, 0, 0, 1, 0]);
    });

    test('pairs drawn from an affine map give that map back', () {
      const known = <double>[
        1.2, -0.1, 0.05, 0, -30, //
        0.1, 0.9, 0.2, 0, 12, //
        -0.3, 0.4, 1.1, 0, 5, //
        0, 0, 0, 1, 0,
      ];
      Color mapped(Color c) {
        final o = apply(known, c);
        return Color.from(alpha: 1, red: o[0] / 255, green: o[1] / 255, blue: o[2] / 255);
      }

      const sources = [
        Color(0xFFFFFFFF),
        Color(0xFFC08040),
        Color(0xFF40A0C0),
        Color(0xFF80C060),
        Color(0xFF606060),
        Color(0xFFE0D0B0),
      ];
      final m = colorMapMatrix([for (final s in sources) (s, mapped(s))]);
      for (var i = 0; i < 20; i++) {
        expect(m[i], closeTo(known[i], 1e-6), reason: 'coefficient $i');
      }
    });

    test('pairs that disagree: the least squares compromise', () {
      // The same grey asked to become black and white lands half way.
      final m = colorMapMatrix(const [
        (Color(0xFF808080), Color(0xFF000000)),
        (Color(0xFF808080), Color(0xFFFFFFFF)),
        (Color(0xFFFF0000), Color(0xFFFF0000)),
        (Color(0xFF00FF00), Color(0xFF00FF00)),
        (Color(0xFF0000FF), Color(0xFF0000FF)),
      ]);
      final out = apply(m, const Color(0xFF808080));
      for (final v in out) {
        expect(v, closeTo(127.5, 1e-6));
      }
    });

    test('fewer than four pairs, or sources on one plane, are refused', () {
      expect(
        () => colorMapMatrix(const [
          (Color(0xFFFFFFFF), Color(0xFFFFFFFF)),
          (Color(0xFF000000), Color(0xFF000000)),
          (Color(0xFFFF0000), Color(0xFFFF0000)),
        ]),
        throwsArgumentError,
      );
      // Four greys sit on one line: their colour cannot be told apart.
      expect(
        () => colorMapMatrix(const [
          (Color(0xFF000000), Color(0xFF000000)),
          (Color(0xFF404040), Color(0xFF404040)),
          (Color(0xFF808080), Color(0xFF808080)),
          (Color(0xFFFFFFFF), Color(0xFFFFFFFF)),
        ]),
        throwsArgumentError,
      );
    });
  });

  group('day and night backgrounds', () {
    double luma(List<double> c) => 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2];

    for (final (name, m, card) in [
      ('day', dayMatrix, PaletteScheme.light.card),
      ('night', nightMatrix, PaletteScheme.dark.card),
    ]) {
      test('$name: streets stand further apart from buildings than in the tiles', () {
        final streets = luma(apply(m, VoyagerColors.streets));
        final buildings = luma(apply(m, VoyagerColors.buildings));
        final before = luma(rgb(VoyagerColors.streets)) - luma(rgb(VoyagerColors.buildings));
        expect(streets - buildings, greaterThan(before * 1.5));
      });

      test('$name: water stays blue, parks stay green', () {
        final water = apply(m, VoyagerColors.water);
        final parks = apply(m, VoyagerColors.parks);
        expect(water[2], greaterThan(water[0] + 20), reason: 'water blue over red');
        expect(parks[1], greaterThan(parks[0] + 10), reason: 'parks green over red');
        expect(parks[1], greaterThan(parks[2]), reason: 'parks green over blue');
      });

      test('$name: the buildings lose a third of their beige at least', () {
        final b = apply(m, VoyagerColors.buildings);
        final before = rgb(VoyagerColors.buildings);
        expect(b[0] - b[2], lessThan((before[0] - before[2]) * 2 / 3));
      });

      test('$name: the station bubbles stand out from the blocks and the ground', () {
        final cardLuma = luma(rgb(card));
        for (final land in [VoyagerColors.ground, VoyagerColors.buildings, VoyagerColors.blocks]) {
          final gap = (luma(apply(m, land)) - cardLuma).abs();
          expect(gap, greaterThan(12), reason: '$land against the bubble');
        }
      });
    }

    test('night: the streets are the lightest, the open land stays dark', () {
      expect(
        luma(apply(nightMatrix, VoyagerColors.streets)),
        greaterThan(luma(apply(nightMatrix, VoyagerColors.buildings)) + 30),
      );
      expect(luma(apply(nightMatrix, VoyagerColors.ground)), lessThan(100));
    });
  });
}
