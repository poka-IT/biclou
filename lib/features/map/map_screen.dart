import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/error/failure.dart';
import '../../core/geo.dart';
import '../../core/log/log.dart';
import '../../data/geo/place.dart';
import '../../data/stations/station.dart';
import '../../domain/nearby.dart';
import '../../domain/plan_places.dart';
import '../../domain/stations_view.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/city.dart';
import '../../state/environment.dart';
import '../../state/location.dart';
import '../../state/news.dart';
import '../../state/planner.dart';
import '../../state/stations.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/chips.dart';
import '../../ui/widgets/failure_view.dart';
import '../ride/keep_screen_on.dart';
import '../ride/ride_banner.dart';
import '../station/station_panel.dart';
import 'base_map.dart';
import 'health_banner.dart';
import 'map_state.dart';
import 'ride_docking_panel.dart';
import 'station_marker.dart';

/// Home: the city's stations on a map, the nearest or selected station in
/// a sheet, the trip planner one tap away.
class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key, required this.contract, this.focus});

  final String contract;

  /// A station to show, by number (`/map?station=N`).
  final int? focus;

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> with TickerProviderStateMixin {
  final _map = MapController();
  final _sheet = DraggableScrollableController();
  AnimationController? _move;
  bool _userMovedCamera = false;
  bool _centeredOnUser = false;

  /// The station of the link, until the stations are known.
  int? _focus;

  /// During a ride, the camera follows the rider until they pan the map;
  /// the locate button resumes it.
  bool _follow = true;
  late final LatLng _initial;

  /// The point a long press made the destination, pinned while the route
  /// view it opened is open.
  LatLng? _pressed;

  static const _sheetMin = 0.14;
  static const _sheetMid = 0.42;
  static const _sheetMax = 0.92;

  @override
  void initState() {
    super.initState();
    _initial = initialCenter(
      saved: ref.read(savedPositionProvider),
      cityCenter: ref.read(currentContractProvider)?.center,
    );
    _focus = widget.focus;
  }

  @override
  void didUpdateWidget(MapScreen old) {
    super.didUpdateWidget(old);
    if (widget.focus != null && widget.focus != old.focus) _focus = widget.focus;
  }

  /// Shows the station of the link once the stations are known, then
  /// drops the link from the location, so that the same link later shows
  /// it again. An unknown number leaves the map as it is.
  void _showFocus(StationsView view) {
    final number = _focus;
    if (number == null || view.isEmpty) return;
    _focus = null;
    final station = view.byNumber(number);
    log.i('map', 'link to a station', {'station': number, 'known': station != null});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (station != null) {
        _userMovedCamera = true;
        _follow = false;
        _select(station);
      }
      // Only while the link is still what shows: a screen pushed since
      // then must stay.
      final router = GoRouter.of(context);
      final shown = router.routerDelegate.currentConfiguration.uri;
      if (shown.path == '/map' && shown.queryParameters.containsKey('station')) {
        router.go('/map');
      }
    });
  }

  @override
  void dispose() {
    _move?.dispose();
    _sheet.dispose();
    _map.dispose();
    super.dispose();
  }

  /// Moves the camera smoothly, keeping [target] above the sheet.
  void _flyTo(LatLng target, {double? zoom}) {
    final camera = _map.camera;
    final endZoom = zoom ?? math.max(camera.zoom, 15.5);
    final size = MediaQuery.sizeOf(context);
    final sheetPx = size.height * (_sheet.isAttached ? _sheet.size : _sheetMid);
    final offset = Offset(0, -math.min(sheetPx, size.height * 0.5) / 2);
    _move?.dispose();
    final controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
    _move = controller;
    final startCenter = camera.center;
    final startZoom = camera.zoom;
    final curve = CurvedAnimation(parent: controller, curve: Curves.easeOutCubic);
    controller.addListener(() {
      final t = curve.value;
      final center = LatLng(
        startCenter.latitude + (target.latitude - startCenter.latitude) * t,
        startCenter.longitude + (target.longitude - startCenter.longitude) * t,
      );
      _map.move(center, startZoom + (endZoom - startZoom) * t, offset: offset * t);
    });
    unawaited(controller.forward());
  }

  void _select(Station s) {
    ref.read(selectedStationProvider.notifier).select(s.number);
    log.i('map', 'station selected', {'station': s.number});
    if (_sheet.isAttached && _sheet.size < _sheetMid) {
      unawaited(
        _sheet.animateTo(
          _sheetMid,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        ),
      );
    }
    _flyTo(s.position);
  }

  /// A long press anywhere on the map. Outside a ride, that point becomes
  /// the destination and the route view opens at once, leaving from the
  /// user's position, as if the point had been picked in the search. During
  /// a ride the map is about docking: the station with a free dock nearest
  /// to the point shows in the sheet.
  void _pressAt(LatLng point) {
    final stations = ref.read(stationsProvider(widget.contract)).stations;
    if (ref.read(ridingProvider)) {
      final dock = nearestUsable(stations, point, MapFilter.docks);
      if (dock == null) return;
      unawaited(HapticFeedback.mediumImpact());
      log.i('map', 'long press while riding', {'station': dock.station.number});
      _follow = false;
      _select(dock.station);
      return;
    }
    unawaited(HapticFeedback.mediumImpact());
    final l = L10n.of(context);
    final near = stationNear(stations, point);
    final destination = Place(
      label: near == null ? l.planMapPoint : l.planMapPointNear(near),
      position: point,
      kind: PlaceKind.point,
    );
    log.i('map', 'long press: destination');
    setState(() => _pressed = point);
    // The planner lives while a screen watches it: held here until the
    // route view, built in the next frame, watches it.
    final hold = ref.listenManual(plannerProvider, (_, _) {});
    ref.read(plannerProvider.notifier).choosePoint(destination);
    WidgetsBinding.instance.addPostFrameCallback((_) => hold.close());
    unawaited(
      context.push('/plan/route').whenComplete(() {
        if (mounted) setState(() => _pressed = null);
      }),
    );
  }

  Future<void> _locate() async {
    final loc = ref.read(userLocationProvider);
    final pos = loc.value?.position;
    if (pos != null) {
      if (ref.read(ridingProvider)) {
        _follow = true;
        ref.read(selectedStationProvider.notifier).select(null);
      }
      _flyTo(pos, zoom: 16);
      return;
    }
    if (loc.hasError) {
      final f = AppFailure.from(loc.error!);
      if (f.kind == FailureKind.location) {
        await ref.read(locationSourceProvider).openSettingsFor(f.code);
      }
      ref.invalidate(userLocationProvider);
    }
  }

  Future<void> _refresh() async {
    log.i('map', 'manual refresh');
    try {
      await Future.wait([
        ref.refresh(liveFeedProvider(widget.contract).future),
        ref.refresh(networkCatalogProvider(widget.contract).future),
      ]);
    } catch (e) {
      if (mounted) {
        showFailureSnack(
          context,
          AppFailure.from(e),
          brand: ref.read(currentContractProvider)?.displayName,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final contract = widget.contract;
    final view = ref.watch(stationsProvider(contract));
    _showFocus(view);
    final riding = ref.watch(ridingProvider);
    // Riding: docks on the pins, the station to dock at highlighted.
    final filter = riding ? MapFilter.docks : ref.watch(mapFilterChoiceProvider);
    // The pin of the station the sheet shows stands out.
    final highlighted =
        ref.watch(selectedStationProvider) ??
        (riding
            ? ref.watch(rideDockingProvider(contract).select((h) => h?.nearestFree?.station.number))
            : ref.watch(nearestStationProvider(contract).select((n) => n?.station.number)));
    final location = ref.watch(userLocationProvider);

    // A ride starts: follow the rider, show where to dock.
    ref.listen(ridingProvider, (prev, next) {
      if (next && prev != true) {
        _follow = true;
        ref.read(selectedStationProvider.notifier).select(null);
        final pos = ref.read(userLocationProvider).value?.position;
        if (pos != null) _flyTo(pos, zoom: 16);
      }
    });

    ref.listen(userLocationProvider.select((l) => l.value?.position), (prev, next) {
      if (next == null) return;
      if (ref.read(ridingProvider) && _follow) {
        _flyTo(next);
        return;
      }
      // First fix: centre on the user once, unless they moved the map.
      if (_centeredOnUser || _userMovedCamera) return;
      _centeredOnUser = true;
      final center = ref.read(currentContractProvider)?.center;
      if (center == null || metresBetween(next, center) < 40000) {
        _map.move(next, math.max(_map.camera.zoom, 15));
      }
    });

    final padding = MediaQuery.paddingOf(context);
    // Riding: the map guides to a free dock, the screen stays on.
    return KeepScreenOn(
      when: riding,
      child: Scaffold(
        body: Stack(
          children: [
            FlutterMap(
              mapController: _map,
              options: MapOptions(
                initialCenter: _initial,
                initialZoom: 15,
                minZoom: 10,
                maxZoom: 19,
                backgroundColor: Palette.background,
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                ),
                onTap: (_, _) {
                  ref.read(selectedStationProvider.notifier).select(null);
                  // A pin left by a route view closed without going back.
                  if (_pressed != null) setState(() => _pressed = null);
                },
                onLongPress: (_, point) => _pressAt(point),
                onPositionChanged: (camera, hasGesture) {
                  if (hasGesture) {
                    _userMovedCamera = true;
                    _follow = false;
                  }
                },
              ),
              children: [
                ...baseMapLayers(context, ref),
                if (location.value case final loc?) _UserDot(location: loc),
                StationMarkersLayer(
                  stations: view.stations,
                  filter: filter,
                  selected: highlighted,
                  onTap: _select,
                ),
                if (_pressed case final point?)
                  MarkerLayer(
                    markers: [
                      Marker(
                        key: const Key('map.pressed'),
                        point: point,
                        width: _PressedPin.size,
                        height: _PressedPin.size,
                        child: const _PressedPin(),
                      ),
                    ],
                  ),
              ],
            ),
            // Top: planner entry, filters, service state.
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: _TopBar(contract: contract, topPadding: padding.top, riding: riding),
            ),
            // Right: refresh and locate, riding above the sheet.
            AnimatedBuilder(
              animation: _sheet,
              builder: (context, _) {
                final h = MediaQuery.sizeOf(context).height;
                final size = _sheet.isAttached ? _sheet.size : _sheetMid;
                return Positioned(
                  right: Space.l,
                  bottom: h * math.min(size, 0.6) + Space.l,
                  child: Column(
                    children: [
                      MapFab(
                        icon: LucideIcons.rotateCw,
                        tooltip: L10n.of(context).refresh,
                        busy: ref.watch(mapRefreshingProvider(contract)),
                        onTap: _refresh,
                      ),
                      const SizedBox(height: Space.m),
                      MapFab(
                        icon: location.hasError
                            ? LucideIcons.locateOff
                            : riding
                            ? LucideIcons.navigation
                            : LucideIcons.locateFixed,
                        tooltip: riding ? L10n.of(context).mapFollow : L10n.of(context).locateMe,
                        onTap: _locate,
                      ),
                    ],
                  ),
                );
              },
            ),
            // Under the sheet, as the buttons: an open sheet covers it.
            _Attribution(
              sheet: _sheet,
              fallback: _sheetMid,
              credit: baseMapCredit(L10n.of(context), ref),
            ),
            DraggableScrollableSheet(
              controller: _sheet,
              initialChildSize: _sheetMid,
              minChildSize: _sheetMin,
              maxChildSize: _sheetMax,
              snap: true,
              snapSizes: const [_sheetMin, _sheetMid, _sheetMax],
              builder: (context, scroll) => _StationSheet(
                contract: contract,
                scroll: scroll,
                view: view,
                onRetry: _refresh,
                riding: riding,
                onStation: _select,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopBar extends ConsumerWidget {
  const _TopBar({required this.contract, required this.topPadding, required this.riding});

  final String contract;
  final double topPadding;

  /// During a ride the pins show docks: no filter to choose.
  final bool riding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final filter = ref.watch(mapFilterChoiceProvider);
    final closings = ref.watch(activeClosingsCountProvider(contract));
    void set(MapFilter f) => ref.read(mapFilterChoiceProvider.notifier).set(f);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Palette.background.withValues(alpha: 0.9),
            Palette.background.withValues(alpha: 0),
          ],
          stops: const [0.55, 1],
        ),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(0, topPadding + Space.s, 0, Space.l),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.l),
              child: Row(
                children: [
                  Expanded(
                    child: Material(
                      color: Palette.card.withValues(alpha: 0.96),
                      borderRadius: BorderRadius.circular(Radii.card),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(Radii.card),
                        onTap: () => context.push('/plan'),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: Space.l,
                            vertical: Space.m,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(Radii.card),
                            border: Border.all(color: Palette.relief),
                          ),
                          child: Row(
                            children: [
                              const Icon(LucideIcons.search, color: Palette.brick, size: 24),
                              const SizedBox(width: Space.m),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      l.mapSearchTitle,
                                      style: TextStyles.rowTitle.copyWith(fontSize: 18),
                                    ),
                                    Text(l.mapSearchSubtitle, style: TextStyles.secondary),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: Space.m),
                  MapFab(
                    icon: LucideIcons.bell,
                    tooltip: l.newsTitle,
                    badge: closings > 0 ? '$closings' : null,
                    onTap: () => context.push('/news'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: Space.m),
            if (!riding)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: Space.l),
                child: Row(
                  children: [
                    FilterPill(
                      label: l.filterBikes,
                      icon: LucideIcons.bike,
                      iconColor: Palette.mechanical,
                      selected: filter == MapFilter.bikes,
                      onTap: () => set(MapFilter.bikes),
                    ),
                    const SizedBox(width: Space.s),
                    FilterPill(
                      label: l.filterElectric,
                      icon: LucideIcons.zap,
                      iconColor: Palette.electric,
                      selected: filter == MapFilter.electric,
                      onTap: () => set(MapFilter.electric),
                    ),
                    const SizedBox(width: Space.s),
                    FilterPill(
                      label: l.filterDocks,
                      icon: LucideIcons.squareParking,
                      iconColor: Palette.docks,
                      selected: filter == MapFilter.docks,
                      onTap: () => set(MapFilter.docks),
                    ),
                    const SizedBox(width: Space.s),
                    FilterPill(
                      label: l.filterTerminal,
                      icon: LucideIcons.creditCard,
                      iconColor: Palette.text2,
                      selected: filter == MapFilter.terminal,
                      onTap: () => set(MapFilter.terminal),
                    ),
                  ],
                ),
              ),
            HealthBanner(contract: contract),
            // Unlock being checked, ride, booking, trip to rate. Always
            // mounted: it also resumes an unlock left unsettled.
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.l, Space.s, Space.l, 0),
              child: RideBanner(contract: contract),
            ),
          ],
        ),
      ),
    );
  }
}

class _StationSheet extends ConsumerWidget {
  const _StationSheet({
    required this.contract,
    required this.scroll,
    required this.view,
    required this.onRetry,
    required this.riding,
    required this.onStation,
  });

  final String contract;
  final ScrollController scroll;
  final StationsView view;
  final VoidCallback onRetry;
  final bool riding;
  final ValueChanged<Station> onStation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final selectedNumber = ref.watch(selectedStationProvider);
    final nearest = ref.watch(nearestStationProvider(contract));
    final brand = ref.watch(currentContractProvider)?.displayName;
    final location = ref.watch(userLocationProvider);
    final selected = selectedNumber == null ? null : view.byNumber(selectedNumber);
    final station = selected ?? nearest?.station;

    final Widget body;
    if (riding && selected == null && !view.isEmpty) {
      body = RideDockingPanel(contract: contract, onStation: onStation);
    } else if (view.isEmpty) {
      body = view.error != null
          ? FailureView(failure: view.error!, onRetry: onRetry, brand: brand)
          : const Padding(
              padding: EdgeInsets.all(Space.xxxl),
              child: Center(child: CircularProgressIndicator()),
            );
    } else if (station == null) {
      body = _NoStation(location: location);
    } else {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          StationSummary(
            contract: contract,
            station: station,
            caption: selected != null ? l.selectedStation : l.nearestStation,
          ),
          const SizedBox(height: Space.xl),
          SectionLabel(l.bikesTitle, padding: const EdgeInsets.only(bottom: Space.s)),
          StationBikes(
            contract: contract,
            station: station,
            onBike: (b) => context.push('/unlock/${station.number}?bike=${b.number}'),
          ),
        ],
      );
    }

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Palette.sheet,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [BoxShadow(color: Color(0x66000000), blurRadius: 24, offset: Offset(0, -4))],
      ),
      child: ListView(
        controller: scroll,
        padding: const EdgeInsets.fromLTRB(Space.page, 0, Space.page, Space.xxl),
        children: [
          Center(
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: Space.m),
              width: 40,
              height: 5,
              decoration: BoxDecoration(
                color: Palette.relief,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
          body,
        ],
      ),
    );
  }
}

class _NoStation extends ConsumerWidget {
  const _NoStation({required this.location});

  final AsyncValue<UserLocation> location;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final failure = location.hasError ? AppFailure.from(location.error!) : null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(failure == null ? l.locating : l.noLocationTitle, style: TextStyles.section),
          const SizedBox(height: Space.s),
          Text(
            failure == null ? l.tapStationHint : l.noLocationBody,
            style: TextStyles.body.copyWith(color: Palette.text2),
          ),
          if (failure != null) ...[
            const SizedBox(height: Space.l),
            OutlinedButton.icon(
              onPressed: () async {
                await ref.read(locationSourceProvider).openSettingsFor(failure.code);
                ref.invalidate(userLocationProvider);
              },
              icon: const Icon(LucideIcons.locateFixed, size: 18),
              label: Text(l.enableLocation),
            ),
          ],
        ],
      ),
    );
  }
}

class _UserDot extends StatelessWidget {
  const _UserDot({required this.location});

  final UserLocation location;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        if (location.accuracy > 15)
          CircleLayer(
            circles: [
              CircleMarker(
                point: location.position,
                radius: location.accuracy,
                useRadiusInMeter: true,
                color: Palette.docks.withValues(alpha: 0.10),
                borderColor: Palette.docks.withValues(alpha: 0.25),
                borderStrokeWidth: 1,
              ),
            ],
          ),
        MarkerLayer(
          markers: [
            Marker(
              point: location.position,
              width: 44,
              height: 44,
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Palette.text.withValues(alpha: 0.12),
                ),
                child: Center(
                  child: Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Palette.text,
                      border: Border.all(color: Palette.background, width: 4),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// The destination a long press set, marked as the route view marks it: a
/// flag in a round badge, centred on the point.
class _PressedPin extends StatelessWidget {
  const _PressedPin();

  static const size = 36.0;

  @override
  Widget build(BuildContext context) {
    final accent = Palette.drop;
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Palette.background,
        border: Border.all(color: accent, width: 2.5),
        boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 6, offset: Offset(0, 2))],
      ),
      child: Center(child: Icon(LucideIcons.flag, size: 18, color: accent)),
    );
  }
}

/// Tile credits (required by the OpenStreetMap and CARTO licences), kept
/// visible just above the sheet whatever its height.
class _Attribution extends StatelessWidget {
  const _Attribution({required this.sheet, required this.fallback, required this.credit});

  final DraggableScrollableController sheet;
  final double fallback;
  final String credit;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: sheet,
      builder: (context, child) {
        final h = MediaQuery.sizeOf(context).height;
        final size = sheet.isAttached ? sheet.size : fallback;
        return Positioned(left: Space.m, bottom: h * math.min(size, 0.6) + Space.xs, child: child!);
      },
      // On a veil: legible over a pin or a busy street.
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Palette.background.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(Radii.chip),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.s, vertical: 2),
            child: Text(
              credit,
              style: TextStyles.secondary.copyWith(fontSize: 10, color: Palette.muted),
            ),
          ),
        ),
      ),
    );
  }
}
