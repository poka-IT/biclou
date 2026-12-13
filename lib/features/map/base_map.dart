import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../state/environment.dart';
import 'tile_http.dart';

const _package = 'legal.p2p.biclou';
const _esri = 'https://server.arcgisonline.com/ArcGIS/rest/services/Canvas';

/// One client for every tile layer of the app, kept for its lifetime: a
/// request gives up and is sent again instead of hanging on a dead
/// connection ([tileHttpClient]). A tile that failed anyway is dropped once
/// out of view, so it is asked again when the map comes back to it.
final _tileClient = tileHttpClient();

/// The background of every map, in the theme in use (docs/api.md §11.2).
///
/// CARTO when the build carries a key: since 25 September 2026 CARTO
/// answers a watermark to a request without one. Two layers in both
/// themes: Voyager without labels, recoloured by [dayFilter] or
/// [nightFilter], and the labels on top, Voyager's as served in the light
/// theme, the dark ones brightened by [nightLabelsFilter] in the dark
/// theme. Only Voyager draws parks and water in colour (`dark_all` paints
/// parks like the ground), and the labels stay out of the recolouring,
/// which would turn their grey to navy. Compared on phone-sized views of
/// Toulouse at zooms 14 to 17 with the station bubbles on top, against
/// Voyager as served, the former night blue filter on `dark_all`,
/// `light_all` and `dark_all` with more contrast, and one-layer Voyager
/// with a matrix (2026-12-13, docs/api.md §11.2). With a key CARTO
/// serves up to zoom 18 (403 beyond) and 512 px tiles under `{r}` = `@2x`,
/// so the retina mode stays at the asked zoom. Otherwise Esri's light or
/// dark grey canvas and its labels, as served, detailed up to zoom 16 in
/// Toulouse and enlarged beyond (zoom 17 answers "Map data not yet
/// available").
List<Widget> baseMapLayers(BuildContext context, WidgetRef ref) {
  final key = ref.watch(appEnvironmentProvider).cartoKey;
  final dark = Theme.of(context).brightness == Brightness.dark;
  if (key == null) {
    final canvas = dark ? 'World_Dark_Gray' : 'World_Light_Gray';
    // No retina mode: it would ask zoom 17 tiles at zoom 16.
    return [
      for (final layer in ['Base', 'Reference'])
        TileLayer(
          urlTemplate: '$_esri/${canvas}_$layer/MapServer/tile/{z}/{y}/{x}',
          userAgentPackageName: _package,
          maxNativeZoom: 16,
          tileProvider: NetworkTileProvider(httpClient: _tileClient),
          evictErrorTileStrategy: EvictErrorTileStrategy.notVisibleRespectMargin,
        ),
    ];
  }
  TileLayer carto(String style) => TileLayer(
    urlTemplate: 'https://basemaps.cartocdn.com/rastertiles/$style/{z}/{x}/{y}{r}.png?key={key}',
    additionalOptions: {'key': key},
    retinaMode: RetinaMode.isHighDensity(context),
    userAgentPackageName: _package,
    maxNativeZoom: 18,
    tileProvider: NetworkTileProvider(httpClient: _tileClient),
    evictErrorTileStrategy: EvictErrorTileStrategy.notVisibleRespectMargin,
  );
  return [
    ColorFiltered(colorFilter: dark ? nightFilter : dayFilter, child: carto('voyager_nolabels')),
    if (dark)
      ColorFiltered(colorFilter: nightLabelsFilter, child: carto('dark_only_labels'))
    else
      carto('voyager_only_labels'),
  ];
}

/// The colours CARTO's Voyager paints Toulouse with, read in its tiles
/// without labels at zooms 14 to 17 (docs/api.md §11.2). Every one of them
/// but water and parks is the white of the streets tinted beige, deeper as
/// the feature is darker.
abstract final class VoyagerColors {
  static const streets = Color(0xFFFFFFFF);

  /// Open land, courtyards and squares.
  static const ground = Color(0xFFFAF6F0);
  static const buildings = Color(0xFFF3EADC);

  /// The darker edge drawn along each building.
  static const buildingSides = Color(0xFFE4DCD0);

  /// Built-up blocks, drawn instead of buildings at zoom 15.
  static const blocks = Color(0xFFEEE5D8);
  static const water = Color(0xFFCBE1E4);
  static const parks = Color(0xFFE3ECD5);
  static const mainRoads = Color(0xFFFEFDD7);
}

/// Voyager for the light theme: the beige turns to a light warm grey,
/// buildings darken against the white streets, water and parks take a
/// clearer blue and green, main roads a pale yellow. The white station
/// bubbles stand out on the grey blocks. The pairs are targets: the best
/// affine map lands near them (buildings `#E1DCD3` for `#DCDBD8`), since
/// taking the beige away also greys the water.
final dayMatrix = colorMapMatrix(const [
  (VoyagerColors.streets, Color(0xFFFFFFFF)),
  (VoyagerColors.ground, Color(0xFFF3F2EF)),
  (VoyagerColors.buildings, Color(0xFFDCDBD8)),
  (VoyagerColors.buildingSides, Color(0xFFC6C5C2)),
  (VoyagerColors.blocks, Color(0xFFD7D6D3)),
  (VoyagerColors.water, Color(0xFF9CCBE6)),
  (VoyagerColors.parks, Color(0xFFBEDDA9)),
  (VoyagerColors.mainRoads, Color(0xFFFFF0B8)),
]);

/// Voyager for the dark theme, in the same order of lightness: the streets
/// are the lightest grey, then open land, then buildings, all neutral and
/// lighter than the near black station bubbles; water a deep blue, parks a
/// grey green, main roads a khaki grey (obtained colours in docs/api.md
/// §11.2).
final nightMatrix = colorMapMatrix(const [
  (VoyagerColors.streets, Color(0xFF5F646E)),
  (VoyagerColors.ground, Color(0xFF474B53)),
  (VoyagerColors.buildings, Color(0xFF34373D)),
  (VoyagerColors.buildingSides, Color(0xFF24272C)),
  (VoyagerColors.blocks, Color(0xFF2E3137)),
  (VoyagerColors.water, Color(0xFF18324A)),
  (VoyagerColors.parks, Color(0xFF23402C)),
  (VoyagerColors.mainRoads, Color(0xFF77705A)),
]);

final dayFilter = ColorFilter.matrix(dayMatrix);
final nightFilter = ColorFilter.matrix(nightMatrix);

/// CARTO's dark labels are mid greys on a black halo: 35 % lighter, they
/// read on the lighter night background.
const nightLabelsFilter = ColorFilter.matrix([
  1.35, 0, 0, 0, 0, //
  0, 1.35, 0, 0, 0, //
  0, 0, 1.35, 0, 0, //
  0, 0, 0, 1, 0,
]);

/// A [ColorFilter.matrix] sending each source colour of [pairs] as close as
/// it can to its target: the affine map of least squares error over the
/// pairs. Four pairs whose sources do not lie on one plane of the RGB cube
/// are met exactly; more pairs give the best compromise between them. The
/// alpha is untouched; offsets are in 0..255, as the filter expects.
List<double> colorMapMatrix(List<(Color, Color)> pairs) {
  if (pairs.length < 4) {
    throw ArgumentError.value(pairs.length, 'pairs', 'An affine colour map needs four pairs');
  }
  List<double> rgb(Color c) => [c.r * 255, c.g * 255, c.b * 255];
  final from = [for (final (s, _) in pairs) rgb(s)];
  final to = [for (final (_, t) in pairs) rgb(t)];
  List<double> mean(List<List<double>> xs) => [
    for (var c = 0; c < 3; c++) xs.fold(0.0, (sum, x) => sum + x[c]) / xs.length,
  ];
  final fromMean = mean(from);
  final toMean = mean(to);
  // Normal equations on centred colours, better conditioned than on raw
  // ones: (XᵀX) A = XᵀY, A[i][c] the weight of input channel i in output c.
  final xx = List.generate(3, (_) => List.filled(3, 0.0));
  final xy = List.generate(3, (_) => List.filled(3, 0.0));
  for (var k = 0; k < pairs.length; k++) {
    for (var i = 0; i < 3; i++) {
      final xi = from[k][i] - fromMean[i];
      for (var j = 0; j < 3; j++) {
        xx[i][j] += xi * (from[k][j] - fromMean[j]);
        xy[i][j] += xi * (to[k][j] - toMean[j]);
      }
    }
  }
  final a = _solve(xx, xy);
  return [
    for (var c = 0; c < 3; c++) ...[
      a[0][c],
      a[1][c],
      a[2][c],
      0,
      toMean[c] - (a[0][c] * fromMean[0] + a[1][c] * fromMean[1] + a[2][c] * fromMean[2]),
    ],
    ...[0, 0, 0, 1, 0],
  ];
}

/// Solves `m · x = b` for a 3 × 3 [m] and three right-hand columns [b], by
/// Gaussian elimination with partial pivoting. Both are consumed.
List<List<double>> _solve(List<List<double>> m, List<List<double>> b) {
  final scale = m[0][0] + m[1][1] + m[2][2];
  for (var col = 0; col < 3; col++) {
    var pivot = col;
    for (var r = col + 1; r < 3; r++) {
      if (m[r][col].abs() > m[pivot][col].abs()) pivot = r;
    }
    if (m[pivot][col].abs() <= 1e-9 * scale) {
      throw ArgumentError('The source colours lie on one plane of the RGB cube');
    }
    final (mRow, bRow) = (m[pivot], b[pivot]);
    m[pivot] = m[col];
    b[pivot] = b[col];
    m[col] = mRow;
    b[col] = bRow;
    for (var r = 0; r < 3; r++) {
      if (r == col) continue;
      final f = m[r][col] / m[col][col];
      for (var j = 0; j < 3; j++) {
        m[r][j] -= f * m[col][j];
        b[r][j] -= f * b[col][j];
      }
    }
  }
  return [
    for (var r = 0; r < 3; r++) [for (var j = 0; j < 3; j++) b[r][j] / m[r][r]],
  ];
}

/// The credit the source of [baseMapLayers] asks for on every map.
String baseMapCredit(L10n l, WidgetRef ref) =>
    ref.watch(appEnvironmentProvider).cartoKey == null ? l.mapCreditEsri : l.mapCreditCarto;
