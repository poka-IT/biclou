// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'routing.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Routes along the streets (FOSSGIS OSRM, docs/api.md §11.3), identified
/// as `Biclou/<version>` and nothing more.
// keepAlive: service singleton, owns its connections and the server's pace
// of one request a second.

@ProviderFor(streetRouter)
final streetRouterProvider = StreetRouterProvider._();

/// Routes along the streets (FOSSGIS OSRM, docs/api.md §11.3), identified
/// as `Biclou/<version>` and nothing more.
// keepAlive: service singleton, owns its connections and the server's pace
// of one request a second.

final class StreetRouterProvider
    extends $FunctionalProvider<StreetRouter, StreetRouter, StreetRouter>
    with $Provider<StreetRouter> {
  /// Routes along the streets (FOSSGIS OSRM, docs/api.md §11.3), identified
  /// as `Biclou/<version>` and nothing more.
  // keepAlive: service singleton, owns its connections and the server's pace
  // of one request a second.
  StreetRouterProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'streetRouterProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$streetRouterHash();

  @$internal
  @override
  $ProviderElement<StreetRouter> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  StreetRouter create(Ref ref) {
    return streetRouter(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(StreetRouter value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<StreetRouter>(value),
    );
  }
}

String _$streetRouterHash() => r'd78662a2c1643891d89a539efdee8312a9c5114b';

/// The street route of [leg]. A failure is not kept: the next screen that
/// asks tries again. Callers draw the straight line meanwhile.

@ProviderFor(streetRoute)
final streetRouteProvider = StreetRouteFamily._();

/// The street route of [leg]. A failure is not kept: the next screen that
/// asks tries again. Callers draw the straight line meanwhile.

final class StreetRouteProvider
    extends
        $FunctionalProvider<
          AsyncValue<StreetRoute>,
          StreetRoute,
          FutureOr<StreetRoute>
        >
    with $FutureModifier<StreetRoute>, $FutureProvider<StreetRoute> {
  /// The street route of [leg]. A failure is not kept: the next screen that
  /// asks tries again. Callers draw the straight line meanwhile.
  StreetRouteProvider._({
    required StreetRouteFamily super.from,
    required RouteLeg super.argument,
  }) : super(
         retry: null,
         name: r'streetRouteProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$streetRouteHash();

  @override
  String toString() {
    return r'streetRouteProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<StreetRoute> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<StreetRoute> create(Ref ref) {
    final argument = this.argument as RouteLeg;
    return streetRoute(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is StreetRouteProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$streetRouteHash() => r'40bd015997888b9ad7df7e2bb059cf6b64f2bea9';

/// The street route of [leg]. A failure is not kept: the next screen that
/// asks tries again. Callers draw the straight line meanwhile.

final class StreetRouteFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<StreetRoute>, RouteLeg> {
  StreetRouteFamily._()
    : super(
        retry: null,
        name: r'streetRouteProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The street route of [leg]. A failure is not kept: the next screen that
  /// asks tries again. Callers draw the straight line meanwhile.

  StreetRouteProvider call(RouteLeg leg) =>
      StreetRouteProvider._(argument: leg, from: this);

  @override
  String toString() => r'streetRouteProvider';
}
