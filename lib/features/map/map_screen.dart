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
import '../../data/stations/bike.dart';
import '../../data/stations/station.dart';
import '../../domain/map_framing.dart';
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
import '../../ui/shown_location.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/chips.dart';
import '../../ui/widgets/failure_view.dart';
import '../../ui/widgets/layout.dart';
import '../account/links.dart';
import '../ride/keep_screen_on.dart';
import '../ride/ride_banner.dart';
import '../station/station_panel.dart';
import '../update/update_banner.dart';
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

  /// The city's details (its centre) were known when the camera was placed.
  /// On a cold start without the list of cities, they come later.
  bool _cityKnown = false;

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
  static const _sheetMax = 0.92;

  /// The sheet at rest, until its content is measured.
  static const _restDefault = 0.36;

  /// The highest resting sheet: the map keeps more than half of the view.
  static const _restCap = 0.45;

  /// The map view's height: the screen above the tab bar.
  double _viewHeight = 0;

  /// How far down the search bar, the filters and the banners cover the map.
  double _barsHeight = 0;

  /// Height of what the sheet shows at rest: the station down to the row
  /// that unfolds its bikes. Null until measured.
  double? _restContent;

  /// The sheet's snap sizes, the resting one in the middle. A new list only
  /// when the resting size changes: the sheet re-snaps on a new list.
  List<double> _snaps = const [_sheetMin, _restDefault, _sheetMax];

  /// The sheet is unfolding onto the bikes: a change of its resting content
  /// meanwhile must not pull it back to rest.
  bool _unfolding = false;

  @override
  void initState() {
    super.initState();
    final city = ref.read(currentContractProvider);
    _cityKnown = city != null;
    _initial = initialCenter(saved: ref.read(savedPositionProvider), cityCenter: city?.center);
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
      final shown = shownLocation(router);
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

  /// The resting size of the sheet: its measured content whole, within
  /// bounds. Keeps [_snaps] in step.
  double get _rest {
    final content = _restContent;
    final rest = content == null || _viewHeight <= 0
        ? _restDefault
        : (content / _viewHeight).clamp(_sheetMin + 0.04, _restCap);
    if (rest != _snaps[1]) _snaps = [_sheetMin, rest, _sheetMax];
    return rest;
  }

  /// The resting content changed height (another station, a notice, the
  /// booking button): the sheet follows unless it is folded down or open.
  /// Snapping leaves it nowhere else than at rest or on its way to it.
  void _onRestContent(double height) {
    if (!mounted || height == _restContent) return;
    final before = _rest;
    setState(() => _restContent = height);
    final after = _rest;
    final size = _sheet.isAttached ? _sheet.size : null;
    if (size != null &&
        !_unfolding &&
        size > _sheetMin + 0.01 &&
        size < _sheetMax - 0.01 &&
        after != before) {
      unawaited(
        _sheet.animateTo(after, duration: const Duration(milliseconds: 200), curve: Curves.easeOut),
      );
    }
  }

  /// The view changed height (a foldable opened, split screen, display
  /// size): the sheet's size is a share of the view, so a resting sheet
  /// would no longer fit its content. It goes back to rest, measured on the
  /// new height; folded down or open, it stays.
  void _onViewResized() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_sheet.isAttached || _unfolding) return;
      final size = _sheet.size;
      if (size > _sheetMin + 0.01 && size < _sheetMax - 0.01) _sheet.jumpTo(_rest);
    });
  }

  /// Unfolds the sheet onto the bikes, or folds it back to rest.
  void _toggleSheet() {
    if (!_sheet.isAttached) return;
    final open = _sheet.size > _rest + 0.02;
    log.i('map', open ? 'sheet folded' : 'sheet unfolded');
    _unfolding = !open;
    unawaited(
      _sheet
          .animateTo(
            open ? _rest : _sheetMax,
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
          )
          .whenComplete(() => _unfolding = false),
    );
  }

  /// Moves the camera smoothly to [target], framed by [focusOffsetY]: a
  /// little above the middle, clear of the bars and of the sheet, at
  /// [sheetSize] or its current size. The pin draws [above] pixels above
  /// the point and [below] under it.
  void _flyTo(
    LatLng target, {
    double? zoom,
    double? sheetSize,
    double above = bubbleMarkerHeight,
    double below = 0,
  }) {
    final camera = _map.camera;
    final endZoom = zoom ?? math.max(camera.zoom, 15.5);
    final view = _viewHeight > 0 ? _viewHeight : MediaQuery.sizeOf(context).height;
    final sheet = sheetSize ?? (_sheet.isAttached ? _sheet.size : _rest);
    final offset = Offset(
      0,
      focusOffsetY(
        viewHeight: view,
        coveredTop: _barsHeight,
        coveredBottom: view * (1 - sheet),
        above: above,
        below: below,
      ),
    );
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

  /// [_flyTo] the user's position: its dot is centred on the point.
  void _flyToUser(LatLng position, {double? zoom}) =>
      _flyTo(position, zoom: zoom, above: _UserDot.size / 2, below: _UserDot.size / 2);

  void _select(Station s) {
    ref.read(selectedStationProvider.notifier).select(s.number);
    log.i('map', 'station selected', {'station': s.number});
    final rest = _rest;
    final size = _sheet.isAttached ? _sheet.size : rest;
    if (_sheet.isAttached && size < rest) {
      unawaited(
        _sheet.animateTo(rest, duration: const Duration(milliseconds: 250), curve: Curves.easeOut),
      );
    }
    // Framed for the sheet as it ends up.
    _flyTo(s.position, sheetSize: math.max(size, rest));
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
      _flyToUser(pos, zoom: 16);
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
        if (pos != null) _flyToUser(pos, zoom: 16);
      }
    });

    // Started before the list of cities was known: the camera opened on the
    // saved position, wherever it was (Toulouse for a user who chose
    // Mulhouse). Once the city is known, the same rule as at the start
    // places it: on the user when in the city, else on the city.
    ref.listen(currentContractProvider.select((c) => c != null), (_, known) {
      if (!known || _cityKnown) return;
      _cityKnown = true;
      if (_userMovedCamera) return;
      final fix = ref.read(userLocationProvider).value?.position;
      final target = initialCenter(
        saved: fix ?? ref.read(savedPositionProvider),
        cityCenter: ref.read(currentContractProvider)?.center,
      );
      final onUser = fix != null && target == fix;
      if (onUser) _centeredOnUser = true;
      log.i('map', 'city known after start', {'onUser': onUser});
      _map.move(target, onUser ? math.max(_map.camera.zoom, 15) : _map.camera.zoom);
    });

    ref.listen(userLocationProvider.select((l) => l.value?.position), (prev, next) {
      if (next == null) return;
      if (ref.read(ridingProvider) && _follow) {
        _flyToUser(next);
        return;
      }
      // Whether the fix lies in the city waits for the city (see above).
      if (!_cityKnown) return;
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
        body: LayoutBuilder(
          builder: (context, box) {
            if (box.maxHeight != _viewHeight) {
              final resized = _viewHeight > 0;
              _viewHeight = box.maxHeight;
              if (resized) _onViewResized();
            }
            final rest = _rest;
            return Stack(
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
                  child: MeasureHeight(
                    onHeight: (h) => _barsHeight = h,
                    child: _TopBar(contract: contract, topPadding: padding.top, riding: riding),
                  ),
                ),
                // Right: refresh and locate, riding above the sheet.
                AnimatedBuilder(
                  animation: _sheet,
                  builder: (context, _) {
                    final size = _sheet.isAttached ? _sheet.size : rest;
                    return Positioned(
                      right: Space.l,
                      bottom: _viewHeight * math.min(size, 0.6) + Space.l,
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
                            tooltip: riding
                                ? L10n.of(context).mapFollow
                                : L10n.of(context).locateMe,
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
                  viewHeight: _viewHeight,
                  fallback: rest,
                  credit: baseMapCredit(L10n.of(context), ref),
                  carto: ref.watch(appEnvironmentProvider).cartoKey != null,
                ),
                DraggableScrollableSheet(
                  controller: _sheet,
                  initialChildSize: rest,
                  minChildSize: _sheetMin,
                  maxChildSize: _sheetMax,
                  snap: true,
                  snapSizes: _snaps,
                  builder: (context, scroll) => _StationSheet(
                    contract: contract,
                    scroll: scroll,
                    view: view,
                    onRetry: _refresh,
                    riding: riding,
                    onStation: _select,
                    sheet: _sheet,
                    rest: rest,
                    onRestHeight: _onRestContent,
                    onToggle: _toggleSheet,
                  ),
                ),
              ],
            );
          },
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
    // A short screen gives the map what the bars can spare: one line of
    // search, tighter gaps (isCompactScreen).
    final compact = isCompactScreen(context);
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
        padding: EdgeInsets.fromLTRB(0, topPadding + Space.s, 0, compact ? Space.s : Space.l),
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
                          padding: EdgeInsets.symmetric(
                            horizontal: Space.l,
                            vertical: compact ? Space.s + 2 : Space.m,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(Radii.card),
                            border: Border.all(color: Palette.relief),
                          ),
                          child: Row(
                            children: [
                              Icon(LucideIcons.search, color: Palette.brick, size: 24),
                              const SizedBox(width: Space.m),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      l.mapSearchTitle,
                                      style: TextStyles.rowTitle.copyWith(fontSize: 18),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    // Gone when it would wrap: 360 pt phones.
                                    if (!compact)
                                      FirstFitText(
                                        [l.mapSearchSubtitle],
                                        style: TextStyles.secondary,
                                        orNothing: true,
                                      ),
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
            // The pills' touch area adds 2 pt above their drawn edge.
            SizedBox(height: compact ? Space.xs : Space.m - 2),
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
            if (!riding) const UpdateBanner(),
          ],
        ),
      ),
    );
  }
}

/// The map's sheet. At rest it shows a station whole, from its name to its
/// actions, and ends on the row that unfolds it onto the station's bikes;
/// that part is measured ([onRestHeight]) so that the resting sheet fits
/// it. During a ride, or without a station, it shows the panel of the case.
class _StationSheet extends ConsumerWidget {
  const _StationSheet({
    required this.contract,
    required this.scroll,
    required this.view,
    required this.onRetry,
    required this.riding,
    required this.onStation,
    required this.sheet,
    required this.rest,
    required this.onRestHeight,
    required this.onToggle,
  });

  final String contract;
  final ScrollController scroll;
  final StationsView view;
  final VoidCallback onRetry;
  final bool riding;
  final ValueChanged<Station> onStation;
  final DraggableScrollableController sheet;

  /// The sheet's resting size: above it, the sheet is open on the bikes.
  final double rest;
  final ValueChanged<double> onRestHeight;

  /// Unfolds the sheet onto the bikes, or folds it back.
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final selectedNumber = ref.watch(selectedStationProvider);
    final nearest = ref.watch(nearestStationProvider(contract));
    final brand = ref.watch(currentContractProvider)?.displayName;
    final location = ref.watch(userLocationProvider);
    final selected = selectedNumber == null ? null : view.byNumber(selectedNumber);
    final station = selected ?? nearest?.station;

    final Widget head;
    Widget? more;
    if (riding && selected == null && !view.isEmpty) {
      head = RideDockingPanel(contract: contract, onStation: onStation);
    } else if (view.isEmpty) {
      head = view.error != null
          ? FailureView(failure: view.error!, onRetry: onRetry, brand: brand)
          : const Padding(
              padding: EdgeInsets.all(Space.xxxl),
              child: Center(child: CircularProgressIndicator()),
            );
    } else if (station == null) {
      head = _NoStation(location: location);
    } else {
      final compact = isCompactScreen(context);
      head = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          StationSummary(
            contract: contract,
            station: station,
            // A tapped station needs no caption: its pin stands out. On a
            // short screen the walk line says it is the near one.
            caption: selected != null || compact ? null : l.nearestStation,
            equipment: !compact,
          ),
          const SizedBox(height: Space.s),
          AnimatedBuilder(
            animation: sheet,
            builder: (context, _) => _BikesRow(
              contract: contract,
              station: station,
              open: sheet.isAttached && sheet.size > rest + 0.02,
              onTap: onToggle,
            ),
          ),
        ],
      );
      final bikes = StationBikes(
        contract: contract,
        station: station,
        onBike: (b) => context.push('/unlock/${station.number}?bike=${b.number}'),
      );
      // Short screens: the equipment notes open with the bikes.
      more = compact
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                StationEquipment(station: station),
                bikes,
              ],
            )
          : bikes;
    }

    return DecoratedBox(
      key: const Key('map.sheet'),
      decoration: BoxDecoration(
        color: Palette.sheet,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [BoxShadow(color: Palette.shadow, blurRadius: 24, offset: const Offset(0, -4))],
      ),
      child: ListView(
        controller: scroll,
        padding: const EdgeInsets.fromLTRB(Space.page, 0, Space.page, Space.xxl),
        children: [
          MeasureHeight(
            onHeight: onRestHeight,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: Space.s),
                    width: 40,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Palette.relief,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
                head,
              ],
            ),
          ),
          ?more,
        ],
      ),
    );
  }
}

/// The last row of the resting sheet, and the head of the bike list once
/// open: how many bikes the station holds, with a chevron that says the
/// sheet unfolds onto them. A tap unfolds it, or folds it back once open.
/// A hairline above sets it apart from the station's actions; it carries
/// no fill, so that it never competes with "Libérer un vélo".
class _BikesRow extends ConsumerWidget {
  const _BikesRow({
    required this.contract,
    required this.station,
    required this.open,
    required this.onTap,
  });

  final String contract;
  final Station station;
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final bikes = ref.watch(stationBikesProvider((contract: contract, station: station.number)));
    // The list once known (it is what unfolds), the station's figure before.
    final count = switch (bikes.value) {
      final list? => list.where((b) => b.status == BikeStatus.available).length,
      null => station.bikes,
    };
    final label = l.mapBikesPeek(count);
    final action = open ? l.mapBikesHide : l.mapBikesShow;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: Palette.relief)),
      ),
      child: Semantics(
        button: true,
        label: label,
        hint: action,
        excludeSemantics: true,
        child: InkWell(
          key: const Key('map.bikes'),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: isCompactScreen(context) ? Space.touch : Space.touch + Space.xs,
            ),
            child: Row(
              children: [
                Icon(LucideIcons.bike, size: 18, color: Palette.text2),
                const SizedBox(width: Space.s),
                // One line whatever the state: the resting sheet is
                // measured on this row, it must not change height as it
                // unfolds.
                Expanded(
                  child: Text(
                    label,
                    style: TextStyles.bodyStrong,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Text(action, style: TextStyles.secondary, maxLines: 1),
                const SizedBox(width: Space.xs),
                AnimatedRotation(
                  turns: open ? 0.5 : 0,
                  duration: const Duration(milliseconds: 200),
                  child: Icon(LucideIcons.chevronUp, size: 20, color: Palette.text2),
                ),
              ],
            ),
          ),
        ),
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
    // Located, yet no station serves the filter within a walk: the
    // network is shut, or the user is away from the city.
    final title = failure != null
        ? l.noLocationTitle
        : location.hasValue
        ? l.noNearbyStation
        : l.locating;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyles.section),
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

  /// The dot's halo, centred on the position.
  static const size = 44.0;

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
              width: size,
              height: size,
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

final _osmCopyright = Uri.parse('https://www.openstreetmap.org/copyright');
final _cartoAttribution = Uri.parse('https://carto.com/attribution/');

/// Tile credits, in the bottom-left corner of the map that shows: on the
/// top edge of the sheet, whatever its height. CARTO asks for "© OpenStreetMap
/// contributors, © CARTO" visible on the map, legible, in any corner, not
/// hidden, faded or behind a click, with OpenStreetMap linked to its
/// copyright page and CARTO to its attribution page (carto.com/attributions,
/// read 2026-12-13); the OSMF guidelines ask for a credit in a corner of an
/// interactive map, seen without any interaction, and the licence found by
/// whoever looks for it (osmfoundation.org/wiki/Licence/Attribution_Guidelines,
/// read 2026-12-13). A tap lists both links. An open sheet covers the map
/// and the credit with it.
class _Attribution extends StatelessWidget {
  const _Attribution({
    required this.sheet,
    required this.viewHeight,
    required this.fallback,
    required this.credit,
    required this.carto,
  });

  final DraggableScrollableController sheet;
  final double viewHeight;
  final double fallback;
  final String credit;

  /// The tiles come from CARTO (else from Esri).
  final bool carto;

  /// Over the map, how high the touch area reaches above the credit.
  static const _reach = 26.0;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: sheet,
      builder: (context, child) {
        final size = sheet.isAttached ? sheet.size : fallback;
        return Positioned(
          left: Space.s,
          bottom: viewHeight * math.min(size, 0.6) + 2,
          child: child!,
        );
      },
      child: Semantics(
        link: true,
        label: credit,
        hint: L10n.of(context).mapCreditSources,
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _sources(context),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Space.xs, _reach, Space.s, 0),
            // On a veil: legible over a pin or a busy street.
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Palette.background.withValues(alpha: 0.75),
                borderRadius: BorderRadius.circular(Radii.chip),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: Space.s, vertical: 2),
                child: Text(
                  credit,
                  style: TextStyles.secondary.copyWith(fontSize: 10, color: Palette.text2),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _sources(BuildContext context) {
    log.i('map', 'map credits opened');
    final l = L10n.of(context);
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (sheet) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Space.page, 0, Space.page, Space.l),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(l.mapCreditSources, style: TextStyles.section),
                const SizedBox(height: Space.m),
                InfoList(
                  children: [
                    InfoRow(
                      icon: LucideIcons.map,
                      title: l.mapCreditOsm,
                      onTap: () => openExternal(context, _osmCopyright),
                    ),
                    if (carto)
                      InfoRow(
                        icon: LucideIcons.layers,
                        title: l.mapCreditCartoTiles,
                        onTap: () => openExternal(context, _cartoAttribution),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
