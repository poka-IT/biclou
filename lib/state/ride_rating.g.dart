// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ride_rating.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Rating the bike of a trip, once (docs/api.md §6.4): "je recommande" is
/// one `POST .../rate`; "je déconseille" runs `CREATE_BIKE_DEFECT` and,
/// only if it succeeded, rates with the reason's `rating`. Keyed by trip
/// id, or by [defectReportKey] for a report without a trip.

@ProviderFor(RatingController)
final ratingControllerProvider = RatingControllerFamily._();

/// Rating the bike of a trip, once (docs/api.md §6.4): "je recommande" is
/// one `POST .../rate`; "je déconseille" runs `CREATE_BIKE_DEFECT` and,
/// only if it succeeded, rates with the reason's `rating`. Keyed by trip
/// id, or by [defectReportKey] for a report without a trip.
final class RatingControllerProvider
    extends $NotifierProvider<RatingController, RatingFlow> {
  /// Rating the bike of a trip, once (docs/api.md §6.4): "je recommande" is
  /// one `POST .../rate`; "je déconseille" runs `CREATE_BIKE_DEFECT` and,
  /// only if it succeeded, rates with the reason's `rating`. Keyed by trip
  /// id, or by [defectReportKey] for a report without a trip.
  RatingControllerProvider._({
    required RatingControllerFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'ratingControllerProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$ratingControllerHash();

  @override
  String toString() {
    return r'ratingControllerProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  RatingController create() => RatingController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RatingFlow value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RatingFlow>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is RatingControllerProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$ratingControllerHash() => r'cbe28d43e6587f2462f614e6bebe98eff52ea417';

/// Rating the bike of a trip, once (docs/api.md §6.4): "je recommande" is
/// one `POST .../rate`; "je déconseille" runs `CREATE_BIKE_DEFECT` and,
/// only if it succeeded, rates with the reason's `rating`. Keyed by trip
/// id, or by [defectReportKey] for a report without a trip.

final class RatingControllerFamily extends $Family
    with
        $ClassFamilyOverride<
          RatingController,
          RatingFlow,
          RatingFlow,
          RatingFlow,
          String
        > {
  RatingControllerFamily._()
    : super(
        retry: null,
        name: r'ratingControllerProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Rating the bike of a trip, once (docs/api.md §6.4): "je recommande" is
  /// one `POST .../rate`; "je déconseille" runs `CREATE_BIKE_DEFECT` and,
  /// only if it succeeded, rates with the reason's `rating`. Keyed by trip
  /// id, or by [defectReportKey] for a report without a trip.

  RatingControllerProvider call(String key) =>
      RatingControllerProvider._(argument: key, from: this);

  @override
  String toString() => r'ratingControllerProvider';
}

/// Rating the bike of a trip, once (docs/api.md §6.4): "je recommande" is
/// one `POST .../rate`; "je déconseille" runs `CREATE_BIKE_DEFECT` and,
/// only if it succeeded, rates with the reason's `rating`. Keyed by trip
/// id, or by [defectReportKey] for a report without a trip.

abstract class _$RatingController extends $Notifier<RatingFlow> {
  late final _$args = ref.$arg as String;
  String get key => _$args;

  RatingFlow build(String key);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<RatingFlow, RatingFlow>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<RatingFlow, RatingFlow>,
              RatingFlow,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}
