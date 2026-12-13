import 'package:biclou/features/map/base_map.dart';
import 'package:biclou/l10n/generated/app_localizations.dart';
import 'package:biclou/state/environment.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fakes.dart';

void main() {
  Future<(List<Widget>, String)> layersWith(WidgetTester tester, String? key) async {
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

  testWidgets('without a key: Esri dark grey and its labels, up to zoom 16', (tester) async {
    final (layers, credit) = await layersWith(tester, null);
    final tiles = layers.cast<TileLayer>();
    expect(tiles.map((t) => t.urlTemplate), [
      contains('World_Dark_Gray_Base'),
      contains('World_Dark_Gray_Reference'),
    ]);
    expect(tiles.map((t) => t.maxNativeZoom), [16, 16]);
    expect(credit, contains('Esri'));
  });

  testWidgets('with a key: CARTO dark_all, the key in every tile URL', (tester) async {
    final (layers, credit) = await layersWith(tester, 'k-123');
    final tile = layers.cast<TileLayer>().single;
    expect(tile.urlTemplate, contains('basemaps.cartocdn.com/rastertiles/dark_all/'));
    expect(tile.urlTemplate, contains('key={key}'));
    expect(tile.additionalOptions, {'key': 'k-123'});
    expect(credit, '© OpenStreetMap © CARTO');
  });

  testWidgets('with a key: up to zoom 18, retina tiles served by CARTO', (tester) async {
    // CARTO answers 403 "raster tiles are available up to zoom 18" beyond,
    // and serves 512 px tiles under `@2x` (measured 2026-12-12).
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.resetDevicePixelRatio);
    final (layers, _) = await layersWith(tester, 'k-123');
    final tile = layers.cast<TileLayer>().single;
    expect(tile.maxNativeZoom, 18);
    expect(tile.resolvedRetinaMode, RetinaMode.server);
  });
}
