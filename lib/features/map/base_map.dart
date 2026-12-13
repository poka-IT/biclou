import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../state/environment.dart';

const _package = 'legal.p2p.biclou';
const _esri = 'https://server.arcgisonline.com/ArcGIS/rest/services/Canvas';

/// The dark background of every map (docs/api.md §11.2).
///
/// CARTO `dark_all` when the build carries a key: since 25 September 2026
/// CARTO answers a watermark to a request without one. With a key it serves
/// up to zoom 18 (403 beyond) and 512 px tiles under `{r}` = `@2x`, so the
/// retina mode stays at the asked zoom. Otherwise Esri's
/// dark grey canvas and its labels, detailed up to zoom 16 in Toulouse and
/// enlarged beyond (zoom 17 answers "Map data not yet available").
List<Widget> baseMapLayers(BuildContext context, WidgetRef ref) {
  final key = ref.watch(appEnvironmentProvider).cartoKey;
  if (key != null) {
    return [
      TileLayer(
        urlTemplate:
            'https://basemaps.cartocdn.com/rastertiles/dark_all/{z}/{x}/{y}{r}.png?key={key}',
        additionalOptions: {'key': key},
        retinaMode: RetinaMode.isHighDensity(context),
        userAgentPackageName: _package,
        maxNativeZoom: 18,
      ),
    ];
  }
  // No retina mode: it would ask zoom 17 tiles at zoom 16.
  return [
    TileLayer(
      urlTemplate: '$_esri/World_Dark_Gray_Base/MapServer/tile/{z}/{y}/{x}',
      userAgentPackageName: _package,
      maxNativeZoom: 16,
    ),
    TileLayer(
      urlTemplate: '$_esri/World_Dark_Gray_Reference/MapServer/tile/{z}/{y}/{x}',
      userAgentPackageName: _package,
      maxNativeZoom: 16,
    ),
  ];
}

/// The credit the source of [baseMapLayers] asks for on every map.
String baseMapCredit(L10n l, WidgetRef ref) =>
    ref.watch(appEnvironmentProvider).cartoKey == null ? l.mapCreditEsri : l.mapCreditCarto;
