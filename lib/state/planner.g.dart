// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'planner.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Recent destinations, most recent first, saved in the preferences.

@ProviderFor(RecentPlaces)
final recentPlacesProvider = RecentPlacesProvider._();

/// Recent destinations, most recent first, saved in the preferences.
final class RecentPlacesProvider
    extends $NotifierProvider<RecentPlaces, List<Place>> {
  /// Recent destinations, most recent first, saved in the preferences.
  RecentPlacesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'recentPlacesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$recentPlacesHash();

  @$internal
  @override
  RecentPlaces create() => RecentPlaces();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<Place> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<Place>>(value),
    );
  }
}

String _$recentPlacesHash() => r'2c0b7610a8a9c1a7a5a0dad3e16bdc8fec596b7f';

/// Recent destinations, most recent first, saved in the preferences.

abstract class _$RecentPlaces extends $Notifier<List<Place>> {
  List<Place> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<List<Place>, List<Place>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<Place>, List<Place>>,
              List<Place>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

@ProviderFor(Planner)
final plannerProvider = PlannerProvider._();

final class PlannerProvider extends $NotifierProvider<Planner, PlannerState> {
  PlannerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'plannerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$plannerHash();

  @$internal
  @override
  Planner create() => Planner();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PlannerState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PlannerState>(value),
    );
  }
}

String _$plannerHash() => r'9b31b1a5458df25914bfaa7239849e2f1b2c840e';

abstract class _$Planner extends $Notifier<PlannerState> {
  PlannerState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<PlannerState, PlannerState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<PlannerState, PlannerState>,
              PlannerState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Bookmarked stations of the signed-in account that exist in [contract],
/// in bookmark order. Empty while signed out or while the profile loads.

@ProviderFor(favoriteStationsForPlan)
final favoriteStationsForPlanProvider = FavoriteStationsForPlanFamily._();

/// Bookmarked stations of the signed-in account that exist in [contract],
/// in bookmark order. Empty while signed out or while the profile loads.

final class FavoriteStationsForPlanProvider
    extends $FunctionalProvider<List<Station>, List<Station>, List<Station>>
    with $Provider<List<Station>> {
  /// Bookmarked stations of the signed-in account that exist in [contract],
  /// in bookmark order. Empty while signed out or while the profile loads.
  FavoriteStationsForPlanProvider._({
    required FavoriteStationsForPlanFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'favoriteStationsForPlanProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$favoriteStationsForPlanHash();

  @override
  String toString() {
    return r'favoriteStationsForPlanProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<List<Station>> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  List<Station> create(Ref ref) {
    final argument = this.argument as String;
    return favoriteStationsForPlan(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<Station> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<Station>>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is FavoriteStationsForPlanProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$favoriteStationsForPlanHash() =>
    r'646062b99ac3c33aa22303e69132f82961d02b7e';

/// Bookmarked stations of the signed-in account that exist in [contract],
/// in bookmark order. Empty while signed out or while the profile loads.

final class FavoriteStationsForPlanFamily extends $Family
    with $FunctionalFamilyOverride<List<Station>, String> {
  FavoriteStationsForPlanFamily._()
    : super(
        retry: null,
        name: r'favoriteStationsForPlanProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Bookmarked stations of the signed-in account that exist in [contract],
  /// in bookmark order. Empty while signed out or while the profile loads.

  FavoriteStationsForPlanProvider call(String contract) =>
      FavoriteStationsForPlanProvider._(argument: contract, from: this);

  @override
  String toString() => r'favoriteStationsForPlanProvider';
}

/// Stations of [contract] whose name matches the query: local, immediate.

@ProviderFor(stationMatches)
final stationMatchesProvider = StationMatchesFamily._();

/// Stations of [contract] whose name matches the query: local, immediate.

final class StationMatchesProvider
    extends $FunctionalProvider<List<Station>, List<Station>, List<Station>>
    with $Provider<List<Station>> {
  /// Stations of [contract] whose name matches the query: local, immediate.
  StationMatchesProvider._({
    required StationMatchesFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'stationMatchesProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$stationMatchesHash();

  @override
  String toString() {
    return r'stationMatchesProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<List<Station>> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  List<Station> create(Ref ref) {
    final argument = this.argument as String;
    return stationMatches(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<Station> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<Station>>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is StationMatchesProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$stationMatchesHash() => r'9b526452635207299463519a05c7ca8b108ab1b4';

/// Stations of [contract] whose name matches the query: local, immediate.

final class StationMatchesFamily extends $Family
    with $FunctionalFamilyOverride<List<Station>, String> {
  StationMatchesFamily._()
    : super(
        retry: null,
        name: r'stationMatchesProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Stations of [contract] whose name matches the query: local, immediate.

  StationMatchesProvider call(String contract) =>
      StationMatchesProvider._(argument: contract, from: this);

  @override
  String toString() => r'stationMatchesProvider';
}

/// Addresses and places matching the query, from the geocoder, once the
/// typing pauses for [searchDebounce]. A newer query cancels the request
/// in flight; the previous results stay visible meanwhile.
///
/// The geocoder gets the text and the city's public centre, never the
/// user's position: [placeMatches] orders the answer on the phone.

@ProviderFor(placeResults)
final placeResultsProvider = PlaceResultsFamily._();

/// Addresses and places matching the query, from the geocoder, once the
/// typing pauses for [searchDebounce]. A newer query cancels the request
/// in flight; the previous results stay visible meanwhile.
///
/// The geocoder gets the text and the city's public centre, never the
/// user's position: [placeMatches] orders the answer on the phone.

final class PlaceResultsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Place>>,
          List<Place>,
          FutureOr<List<Place>>
        >
    with $FutureModifier<List<Place>>, $FutureProvider<List<Place>> {
  /// Addresses and places matching the query, from the geocoder, once the
  /// typing pauses for [searchDebounce]. A newer query cancels the request
  /// in flight; the previous results stay visible meanwhile.
  ///
  /// The geocoder gets the text and the city's public centre, never the
  /// user's position: [placeMatches] orders the answer on the phone.
  PlaceResultsProvider._({
    required PlaceResultsFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'placeResultsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$placeResultsHash();

  @override
  String toString() {
    return r'placeResultsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<Place>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<Place>> create(Ref ref) {
    final argument = this.argument as String;
    return placeResults(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is PlaceResultsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$placeResultsHash() => r'af00818c11fb85659001f333f2108ade520a0def';

/// Addresses and places matching the query, from the geocoder, once the
/// typing pauses for [searchDebounce]. A newer query cancels the request
/// in flight; the previous results stay visible meanwhile.
///
/// The geocoder gets the text and the city's public centre, never the
/// user's position: [placeMatches] orders the answer on the phone.

final class PlaceResultsFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<Place>>, String> {
  PlaceResultsFamily._()
    : super(
        retry: null,
        name: r'placeResultsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Addresses and places matching the query, from the geocoder, once the
  /// typing pauses for [searchDebounce]. A newer query cancels the request
  /// in flight; the previous results stay visible meanwhile.
  ///
  /// The geocoder gets the text and the city's public centre, never the
  /// user's position: [placeMatches] orders the answer on the phone.

  PlaceResultsProvider call(String contract) =>
      PlaceResultsProvider._(argument: contract, from: this);

  @override
  String toString() => r'placeResultsProvider';
}

/// [placeResults] nearest first from the user, when the position is known.
/// A move of the user reorders the list without asking the geocoder again.

@ProviderFor(placeMatches)
final placeMatchesProvider = PlaceMatchesFamily._();

/// [placeResults] nearest first from the user, when the position is known.
/// A move of the user reorders the list without asking the geocoder again.

final class PlaceMatchesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Place>>,
          AsyncValue<List<Place>>,
          AsyncValue<List<Place>>
        >
    with $Provider<AsyncValue<List<Place>>> {
  /// [placeResults] nearest first from the user, when the position is known.
  /// A move of the user reorders the list without asking the geocoder again.
  PlaceMatchesProvider._({
    required PlaceMatchesFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'placeMatchesProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$placeMatchesHash();

  @override
  String toString() {
    return r'placeMatchesProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<AsyncValue<List<Place>>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AsyncValue<List<Place>> create(Ref ref) {
    final argument = this.argument as String;
    return placeMatches(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<List<Place>> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncValue<List<Place>>>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is PlaceMatchesProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$placeMatchesHash() => r'121c650b4505c1af399eb739b076aab185f8d5e8';

/// [placeResults] nearest first from the user, when the position is known.
/// A move of the user reorders the list without asking the geocoder again.

final class PlaceMatchesFamily extends $Family
    with $FunctionalFamilyOverride<AsyncValue<List<Place>>, String> {
  PlaceMatchesFamily._()
    : super(
        retry: null,
        name: r'placeMatchesProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// [placeResults] nearest first from the user, when the position is known.
  /// A move of the user reorders the list without asking the geocoder again.

  PlaceMatchesProvider call(String contract) =>
      PlaceMatchesProvider._(argument: contract, from: this);

  @override
  String toString() => r'placeMatchesProvider';
}

/// Name of the station nearest to the user within about 500 m, to label
/// "Ma position · près de …"; null without a position or a station close
/// enough. From the stations in memory, without any network.

@ProviderFor(hereStation)
final hereStationProvider = HereStationFamily._();

/// Name of the station nearest to the user within about 500 m, to label
/// "Ma position · près de …"; null without a position or a station close
/// enough. From the stations in memory, without any network.

final class HereStationProvider
    extends $FunctionalProvider<String?, String?, String?>
    with $Provider<String?> {
  /// Name of the station nearest to the user within about 500 m, to label
  /// "Ma position · près de …"; null without a position or a station close
  /// enough. From the stations in memory, without any network.
  HereStationProvider._({
    required HereStationFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'hereStationProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$hereStationHash();

  @override
  String toString() {
    return r'hereStationProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<String?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  String? create(Ref ref) {
    final argument = this.argument as String;
    return hereStation(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String?>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is HereStationProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$hereStationHash() => r'b8b421517a46c9f761972508182de07d28a925c5';

/// Name of the station nearest to the user within about 500 m, to label
/// "Ma position · près de …"; null without a position or a station close
/// enough. From the stations in memory, without any network.

final class HereStationFamily extends $Family
    with $FunctionalFamilyOverride<String?, String> {
  HereStationFamily._()
    : super(
        retry: null,
        name: r'hereStationProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Name of the station nearest to the user within about 500 m, to label
  /// "Ma position · près de …"; null without a position or a station close
  /// enough. From the stations in memory, without any network.

  HereStationProvider call(String contract) =>
      HereStationProvider._(argument: contract, from: this);

  @override
  String toString() => r'hereStationProvider';
}

/// The advised trip, computed by [planWithChoice] from the live stations
/// and the user's position: recomputed when either changes.

@ProviderFor(tripPlan)
final tripPlanProvider = TripPlanFamily._();

/// The advised trip, computed by [planWithChoice] from the live stations
/// and the user's position: recomputed when either changes.

final class TripPlanProvider
    extends $FunctionalProvider<PlanStatus, PlanStatus, PlanStatus>
    with $Provider<PlanStatus> {
  /// The advised trip, computed by [planWithChoice] from the live stations
  /// and the user's position: recomputed when either changes.
  TripPlanProvider._({
    required TripPlanFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'tripPlanProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$tripPlanHash();

  @override
  String toString() {
    return r'tripPlanProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<PlanStatus> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PlanStatus create(Ref ref) {
    final argument = this.argument as String;
    return tripPlan(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PlanStatus value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PlanStatus>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is TripPlanProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$tripPlanHash() => r'd4f894fa323f4f1ca20d0d76cc9330389337cbee';

/// The advised trip, computed by [planWithChoice] from the live stations
/// and the user's position: recomputed when either changes.

final class TripPlanFamily extends $Family
    with $FunctionalFamilyOverride<PlanStatus, String> {
  TripPlanFamily._()
    : super(
        retry: null,
        name: r'tripPlanProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The advised trip, computed by [planWithChoice] from the live stations
  /// and the user's position: recomputed when either changes.

  TripPlanProvider call(String contract) =>
      TripPlanProvider._(argument: contract, from: this);

  @override
  String toString() => r'tripPlanProvider';
}
