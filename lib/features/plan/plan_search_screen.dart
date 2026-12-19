import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/error/failure.dart';
import '../../core/format.dart';
import '../../core/geo.dart';
import '../../data/geo/place.dart';
import '../../data/stations/station.dart';
import '../../domain/plan_places.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/location.dart';
import '../../state/planner.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/chips.dart';
import '../../ui/widgets/failure_view.dart';
import '../../ui/widgets/layout.dart';
import 'plan_widgets.dart';

/// "Où allez-vous ?": the two ends of the trip, the bike kind, and the
/// matching stations, places and recent destinations.
class PlanSearchScreen extends ConsumerStatefulWidget {
  const PlanSearchScreen({super.key, required this.contract});

  final String contract;

  @override
  ConsumerState<PlanSearchScreen> createState() => _PlanSearchScreenState();
}

class _PlanSearchScreenState extends ConsumerState<PlanSearchScreen> {
  final _text = TextEditingController();
  final _focus = FocusNode();

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  Planner get _planner => ref.read(plannerProvider.notifier);

  void _edit(PlannerField field) {
    _planner.edit(field);
    _text.clear();
    _focus.requestFocus();
  }

  void _clear() {
    final s = ref.read(plannerProvider);
    if (s.query.isEmpty && s.editing == PlannerField.destination && s.destination != null) {
      _planner.clearDestination();
    } else {
      _planner.setQuery('');
    }
    _text.clear();
    _focus.requestFocus();
  }

  void _choose(Place place) {
    final editingOrigin = ref.read(plannerProvider).editing == PlannerField.origin;
    _planner.choose(place);
    final s = ref.read(plannerProvider);
    if (editingOrigin) {
      // The destination is edited next, or the trip shown when known.
      if (s.destination == null) {
        _text.clear();
        _focus.requestFocus();
        return;
      }
      _text.text = s.destination!.label;
    } else {
      _text.text = place.label;
    }
    _focus.unfocus();
    context.push('/plan/route');
  }

  void _useMyPosition() {
    _planner.useMyPosition();
    final destination = ref.read(plannerProvider).destination;
    _text.text = destination?.label ?? '';
    if (destination == null) {
      _focus.requestFocus();
    } else {
      _focus.unfocus();
      context.push('/plan/route');
    }
  }

  void _swap() {
    _planner.swap();
    _text.text = ref.read(plannerProvider).destination?.label ?? '';
  }

  Place _stationPlace(Station s) => Place(
    label: s.name,
    detail: s.address,
    position: s.position,
    kind: PlaceKind.station,
    station: s.number,
  );

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final s = ref.watch(plannerProvider);
    final nearStation = ref.watch(hereStationProvider(widget.contract));
    final here = ref.watch(userLocationProvider.select((v) => v.value?.position));

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.page, Space.m, Space.page, Space.m),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  RoundIconButton(
                    icon: LucideIcons.chevronLeft,
                    tooltip: l.planBack,
                    onTap: () => context.canPop() ? context.pop() : context.go('/map'),
                  ),
                  const SizedBox(width: Space.m),
                  Expanded(
                    child: _EndsCard(
                      state: s,
                      nearStation: nearStation,
                      text: _text,
                      focus: _focus,
                      onQuery: _planner.setQuery,
                      onEdit: _edit,
                      onClear: _clear,
                      onSwap: _swap,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _Results(
                contract: widget.contract,
                state: s,
                here: here,
                onPlace: _choose,
                onStation: (st) => _choose(_stationPlace(st)),
                onMyPosition: _useMyPosition,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The departure and arrival fields (mockup: one card, two rows).
class _EndsCard extends StatelessWidget {
  const _EndsCard({
    required this.state,
    required this.nearStation,
    required this.text,
    required this.focus,
    required this.onQuery,
    required this.onEdit,
    required this.onClear,
    required this.onSwap,
  });

  final PlannerState state;

  /// Station within about 500 m of the user, naming "Ma position".
  final String? nearStation;
  final TextEditingController text;
  final FocusNode focus;
  final ValueChanged<String> onQuery;
  final ValueChanged<PlannerField> onEdit;
  final VoidCallback onClear;
  final VoidCallback onSwap;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final origin = state.origin;
    final near = nearStation;
    final originText =
        origin?.label ?? (near == null ? l.planMyPosition : l.planMyPositionNear(near));
    final canSwap = origin != null && state.destination != null;

    Widget field(PlannerField which, String hint) => TextField(
      key: ValueKey('plan-field-${which.name}'),
      controller: text,
      focusNode: focus,
      autofocus: true,
      onChanged: onQuery,
      textInputAction: TextInputAction.search,
      style: TextStyles.rowTitle.copyWith(fontSize: 18),
      cursorColor: Palette.brick,
      decoration: InputDecoration(
        hintText: hint,
        isDense: true,
        filled: false,
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        contentPadding: const EdgeInsets.symmetric(vertical: Space.xs),
      ),
    );

    Widget row({
      required Widget icon,
      required String label,
      required Widget value,
      VoidCallback? onTap,
      Widget? trailing,
    }) => InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Space.l, Space.s, Space.xs, Space.s),
          child: Row(
            children: [
              SizedBox(width: 24, child: Center(child: icon)),
              const SizedBox(width: Space.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(label, style: TextStyles.secondary),
                    value,
                  ],
                ),
              ),
              ?trailing,
            ],
          ),
        ),
      ),
    );

    final editingOrigin = state.editing == PlannerField.origin;
    final clear = IconButton(
      onPressed: onClear,
      tooltip: l.planClear,
      icon: Icon(LucideIcons.x, size: 20, color: Palette.text2),
    );
    final originDot = Container(
      width: 16,
      height: 16,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Palette.text,
        border: Border.all(color: Palette.relief, width: 4),
      ),
    );

    return Material(
      color: Palette.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.card),
        side: BorderSide(color: Palette.field),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          Expanded(
            child: Column(
              children: [
                row(
                  icon: originDot,
                  label: l.planOriginLabel,
                  value: editingOrigin
                      ? field(PlannerField.origin, l.planOriginHint)
                      : Text(
                          originText,
                          style: TextStyles.rowTitle.copyWith(fontSize: 18),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                  onTap: editingOrigin ? null : () => onEdit(PlannerField.origin),
                  trailing: editingOrigin ? clear : null,
                ),
                Divider(
                  height: 1,
                  thickness: 1,
                  color: Palette.field,
                  indent: Space.l + 24 + Space.m,
                ),
                row(
                  icon: Icon(LucideIcons.flag, size: 20, color: Palette.drop),
                  label: l.planDestinationLabel,
                  value: editingOrigin
                      ? Text(
                          state.destination?.label ?? l.planDestinationHint,
                          style: TextStyles.rowTitle.copyWith(
                            fontSize: 18,
                            color: state.destination == null ? Palette.muted : Palette.text,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        )
                      : field(PlannerField.destination, l.planDestinationHint),
                  onTap: editingOrigin ? () => onEdit(PlannerField.destination) : null,
                  trailing:
                      !editingOrigin &&
                          (state.query.isNotEmpty ||
                              state.destination != null ||
                              text.text.isNotEmpty)
                      ? clear
                      : null,
                ),
              ],
            ),
          ),
          if (canSwap)
            IconButton(
              onPressed: onSwap,
              tooltip: l.planSwap,
              icon: Icon(LucideIcons.arrowUpDown, size: 22, color: Palette.text),
            ),
        ],
      ),
    );
  }
}

class _Results extends ConsumerWidget {
  const _Results({
    required this.contract,
    required this.state,
    required this.here,
    required this.onPlace,
    required this.onStation,
    required this.onMyPosition,
  });

  final String contract;
  final PlannerState state;
  final LatLng? here;
  final ValueChanged<Place> onPlace;
  final ValueChanged<Station> onStation;
  final VoidCallback onMyPosition;

  String _withDistance(L10n l, String detail, LatLng at) {
    final h = here;
    if (h == null) return detail;
    final d = Fmt.distance(metresBetween(h, at));
    return detail.isEmpty ? d : l.planDetailDistance(detail, d);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final query = state.query.trim();
    final children = <Widget>[];

    if (state.editing == PlannerField.origin) {
      children.add(
        ResultGroup(
          children: [
            ResultRow(
              leading: IconTile(icon: LucideIcons.locateFixed, color: Palette.docks),
              title: l.planUseMyPosition,
              onTap: onMyPosition,
            ),
          ],
        ),
      );
    }

    if (query.isEmpty) {
      final favorites = ref.watch(favoriteStationsForPlanProvider(contract));
      final recents = recentsWithoutFavorites(ref.watch(recentPlacesProvider), {
        for (final s in favorites) s.number,
      });
      if (favorites.isNotEmpty) {
        children
          ..add(SectionLabel(l.planFavorites))
          ..add(
            ResultGroup(
              children: [
                for (final st in favorites)
                  ResultRow(
                    key: Key('plan.favorite.${st.number}'),
                    leading: IconTile(
                      icon: LucideIcons.heart,
                      color: Palette.brickLight,
                      background: Palette.chipBrick,
                    ),
                    title: st.name,
                    subtitle: _withDistance(
                      l,
                      st.address.isEmpty
                          ? l.stationNumber(st.number)
                          : l.stationNumberAddress(st.number, st.address),
                      st.position,
                    ),
                    trailing: CompactCounts(
                      mechanical: st.mechanical,
                      electrical: st.electrical,
                      docks: st.stands,
                      dim: st.state != StationState.ok,
                    ),
                    onTap: () => onStation(st),
                  ),
              ],
            ),
          );
      }
      if (recents.isNotEmpty) {
        children
          ..add(SectionLabel(l.planRecents))
          ..add(
            ResultGroup(
              children: [
                for (final p in recents)
                  ResultRow(
                    leading: IconTile(
                      icon: p.kind == PlaceKind.station
                          ? LucideIcons.squareParking
                          : LucideIcons.history,
                    ),
                    title: p.label,
                    subtitle: _withDistance(l, p.detail, p.position),
                    onTap: () => onPlace(p),
                    trailing: IconButton(
                      onPressed: () => ref.read(recentPlacesProvider.notifier).forget(p),
                      tooltip: l.planForget,
                      icon: Icon(LucideIcons.x, size: 18, color: Palette.muted),
                    ),
                  ),
              ],
            ),
          );
      }
      if (favorites.isNotEmpty || recents.isNotEmpty) {
        // The other way to a destination: a long press on the map.
        if (state.editing == PlannerField.destination) {
          children.add(
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.page, Space.l, Space.page, 0),
              child: Text(l.planPressMapHint, style: TextStyles.secondary),
            ),
          );
        }
      } else if (state.editing == PlannerField.destination) {
        children.add(
          EmptyState(
            icon: LucideIcons.mapPinned,
            title: l.planEmptyTitle,
            body: l.planEmptyBody,
            action: Text(
              l.planPressMapHint,
              style: TextStyles.secondary,
              textAlign: TextAlign.center,
            ),
          ),
        );
      }
    } else {
      final stations = ref.watch(stationMatchesProvider(contract));
      final places = ref.watch(placeMatchesProvider(contract));
      if (stations.isNotEmpty) {
        children
          ..add(SectionLabel(l.planStations))
          ..add(
            ResultGroup(
              children: [
                for (final st in stations)
                  ResultRow(
                    leading: IconTile(icon: LucideIcons.squareParking, color: Palette.docks),
                    title: st.name,
                    subtitle: _withDistance(
                      l,
                      st.address.isEmpty
                          ? l.stationNumber(st.number)
                          : l.stationNumberAddress(st.number, st.address),
                      st.position,
                    ),
                    trailing: CompactCounts(
                      mechanical: st.mechanical,
                      electrical: st.electrical,
                      docks: st.stands,
                      dim: st.state != StationState.ok,
                    ),
                    onTap: () => onStation(st),
                  ),
              ],
            ),
          );
      }
      final list = places.value ?? const <Place>[];
      final failure = places.hasError ? AppFailure.from(places.error!) : null;
      if (list.isNotEmpty) {
        children
          ..add(SectionLabel(l.planPlaces))
          ..add(
            ResultGroup(
              children: [
                for (final p in list)
                  ResultRow(
                    leading: IconTile(icon: placeIcon(p.kind)),
                    title: p.label,
                    subtitle: _withDistance(l, p.detail, p.position),
                    onTap: () => onPlace(p),
                  ),
              ],
            ),
          )
          ..add(
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.page, Space.s, Space.page, 0),
              child: Text(
                l.planPlacesCredit,
                style: TextStyles.secondary.copyWith(fontSize: 11, color: Palette.muted),
              ),
            ),
          );
      }
      if (failure != null && failure.kind != FailureKind.cancelled && !places.isLoading) {
        children.add(
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.page, Space.l, Space.page, 0),
            child: FailureBanner(
              failure: failure,
              brand: l.planSearchService,
              onRetry: () => ref.invalidate(placeResultsProvider(contract)),
            ),
          ),
        );
      } else if (places.isLoading && list.isEmpty && query.length >= minPlaceQuery) {
        children.add(
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.page, Space.xl, Space.page, 0),
            child: Row(
              children: [
                const SizedBox.square(
                  dimension: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: Space.m),
                Text(l.planSearching, style: TextStyles.secondary),
              ],
            ),
          ),
        );
      } else if (!places.isLoading && list.isEmpty && stations.isEmpty && failure == null) {
        children.add(
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.page, Space.xl, Space.page, 0),
            child: Text(
              l.planNoResult(query),
              style: TextStyles.body.copyWith(color: Palette.text2),
            ),
          ),
        );
      }
    }

    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.only(
        top: Space.s,
        bottom: Space.xxl + MediaQuery.paddingOf(context).bottom,
      ),
      children: children,
    );
  }
}
