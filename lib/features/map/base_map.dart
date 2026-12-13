import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../state/environment.dart';

const _package = 'legal.p2p.biclou';
const _esri = 'https://server.arcgisonline.com/ArcGIS/rest/services/Canvas';

/// The background of every map, in the theme in use (docs/api.md §11.2).
///
/// CARTO when the build carries a key: since 25 September 2026 CARTO
/// answers a watermark to a request without one. Voyager in the light
/// theme, `dark_all` recoloured by [nightFilter] in the dark one. With a key
/// CARTO serves up to zoom 18 (403 beyond) and 512 px tiles under `{r}` =
/// `@2x`, so the retina mode stays at the asked zoom. Otherwise Esri's
/// light or dark grey canvas and its labels, detailed up to zoom 16 in
/// Toulouse and enlarged beyond (zoom 17 answers "Map data not yet
/// available").
List<Widget> baseMapLayers(BuildContext context, WidgetRef ref) {
  final key = ref.watch(appEnvironmentProvider).cartoKey;
  final dark = Theme.of(context).brightness == Brightness.dark;
  final List<Widget> layers;
  if (key != null) {
    final style = dark ? 'dark_all' : 'voyager';
    layers = [
      TileLayer(
        urlTemplate:
            'https://basemaps.cartocdn.com/rastertiles/$style/{z}/{x}/{y}{r}.png?key={key}',
        additionalOptions: {'key': key},
        retinaMode: RetinaMode.isHighDensity(context),
        userAgentPackageName: _package,
        maxNativeZoom: 18,
      ),
    ];
  } else {
    final canvas = dark ? 'World_Dark_Gray' : 'World_Light_Gray';
    // No retina mode: it would ask zoom 17 tiles at zoom 16.
    layers = [
      TileLayer(
        urlTemplate: '$_esri/${canvas}_Base/MapServer/tile/{z}/{y}/{x}',
        userAgentPackageName: _package,
        maxNativeZoom: 16,
      ),
      TileLayer(
        urlTemplate: '$_esri/${canvas}_Reference/MapServer/tile/{z}/{y}/{x}',
        userAgentPackageName: _package,
        maxNativeZoom: 16,
      ),
    ];
  }
  if (!dark) return layers;
  return [for (final l in layers) ColorFiltered(colorFilter: nightFilter, child: l)];
}

/// Turns the flat greys of the dark tiles into a night blue: the luminance
/// of each pixel runs from a deep navy (black) to a pale blue white (white),
/// and the tiles' own slight hues come back stronger, so that water,
/// parks and main roads stand apart. Streets and blocks come out a little
/// lighter than the original, the station bubbles (near black) and the
/// orange of the ride stand out more. Compared on CARTO tiles of Toulouse
/// at zooms 14 to 16 with a contrast lift, a cool tint and a saturation
/// boost (docs/api.md §11.2).
final nightFilter = ColorFilter.matrix(
  duotoneMatrix(const Color(0xFF0F192C), const Color(0xFFE8EEF7), chroma: 1.5),
);

/// A [ColorFilter.matrix] mapping the luminance (Rec. 709) of a pixel from
/// [low] (black) to [high] (white), plus [chroma] times the pixel's own
/// distance from its grey. Offsets are in 0..255, as the filter expects.
List<double> duotoneMatrix(Color low, Color high, {double chroma = 0}) {
  const weights = [0.2126, 0.7152, 0.0722];
  final lo = [low.r, low.g, low.b];
  final hi = [high.r, high.g, high.b];
  return [
    for (var c = 0; c < 3; c++) ...[
      for (var j = 0; j < 3; j++)
        (hi[c] - lo[c]) * weights[j] + chroma * ((j == c ? 1 : 0) - weights[j]),
      0,
      lo[c] * 255,
    ],
    ...[0, 0, 0, 1, 0],
  ];
}

/// The credit the source of [baseMapLayers] asks for on every map.
String baseMapCredit(L10n l, WidgetRef ref) =>
    ref.watch(appEnvironmentProvider).cartoKey == null ? l.mapCreditEsri : l.mapCreditCarto;
