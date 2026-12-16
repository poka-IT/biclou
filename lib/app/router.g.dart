// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'router.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The app's routes. Each feature owns its list (`lib/features/*/routes.dart`);
/// this file only composes them. Built once; redirects re-run when the city
/// choice changes, through `refreshListenable`.
// keepAlive: the router must survive as long as the app.

@ProviderFor(router)
final routerProvider = RouterProvider._();

/// The app's routes. Each feature owns its list (`lib/features/*/routes.dart`);
/// this file only composes them. Built once; redirects re-run when the city
/// choice changes, through `refreshListenable`.
// keepAlive: the router must survive as long as the app.

final class RouterProvider
    extends $FunctionalProvider<GoRouter, GoRouter, GoRouter>
    with $Provider<GoRouter> {
  /// The app's routes. Each feature owns its list (`lib/features/*/routes.dart`);
  /// this file only composes them. Built once; redirects re-run when the city
  /// choice changes, through `refreshListenable`.
  // keepAlive: the router must survive as long as the app.
  RouterProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'routerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$routerHash();

  @$internal
  @override
  $ProviderElement<GoRouter> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  GoRouter create(Ref ref) {
    return router(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GoRouter value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GoRouter>(value),
    );
  }
}

String _$routerHash() => r'0d5c8126c3643218023e58ced4193873413cdbf9';
