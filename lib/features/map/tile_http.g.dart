// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tile_http.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// One client for every tile layer of the app, on the app's HTTP stack
/// (URLSession on iOS): a request gives up and is sent again instead of
/// hanging on a dead connection ([tileHttpClient]).
// keepAlive: one client, hence one connection pool, for every map.

@ProviderFor(tileClient)
final tileClientProvider = TileClientProvider._();

/// One client for every tile layer of the app, on the app's HTTP stack
/// (URLSession on iOS): a request gives up and is sent again instead of
/// hanging on a dead connection ([tileHttpClient]).
// keepAlive: one client, hence one connection pool, for every map.

final class TileClientProvider
    extends $FunctionalProvider<Client, Client, Client>
    with $Provider<Client> {
  /// One client for every tile layer of the app, on the app's HTTP stack
  /// (URLSession on iOS): a request gives up and is sent again instead of
  /// hanging on a dead connection ([tileHttpClient]).
  // keepAlive: one client, hence one connection pool, for every map.
  TileClientProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'tileClientProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$tileClientHash();

  @$internal
  @override
  $ProviderElement<Client> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Client create(Ref ref) {
    return tileClient(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Client value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Client>(value),
    );
  }
}

String _$tileClientHash() => r'ae23a69c5914ec64432d0de37499bc484fa7daf9';
