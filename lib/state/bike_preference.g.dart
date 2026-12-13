// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bike_preference.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The kind of bike preselected on the unlock screen when nothing else
/// chose one (Préférences, Vélo présélectionné). None by default: the best
/// rated free bike, whatever its kind.
// keepAlive: a user preference kept across screens.

@ProviderFor(PreferredBike)
final preferredBikeProvider = PreferredBikeProvider._();

/// The kind of bike preselected on the unlock screen when nothing else
/// chose one (Préférences, Vélo présélectionné). None by default: the best
/// rated free bike, whatever its kind.
// keepAlive: a user preference kept across screens.
final class PreferredBikeProvider
    extends $NotifierProvider<PreferredBike, BikeChoice> {
  /// The kind of bike preselected on the unlock screen when nothing else
  /// chose one (Préférences, Vélo présélectionné). None by default: the best
  /// rated free bike, whatever its kind.
  // keepAlive: a user preference kept across screens.
  PreferredBikeProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'preferredBikeProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$preferredBikeHash();

  @$internal
  @override
  PreferredBike create() => PreferredBike();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BikeChoice value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BikeChoice>(value),
    );
  }
}

String _$preferredBikeHash() => r'd6fdeb07bf8192798aaff50f3b3dd991ac77a046';

/// The kind of bike preselected on the unlock screen when nothing else
/// chose one (Préférences, Vélo présélectionné). None by default: the best
/// rated free bike, whatever its kind.
// keepAlive: a user preference kept across screens.

abstract class _$PreferredBike extends $Notifier<BikeChoice> {
  BikeChoice build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<BikeChoice, BikeChoice>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<BikeChoice, BikeChoice>,
              BikeChoice,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
