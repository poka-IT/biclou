// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'log_share.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The log export and share sheet; widget tests replace it, since file and
/// plugin calls never end in the simulated clock.
// keepAlive: stateless service.

@ProviderFor(logSharer)
final logSharerProvider = LogSharerProvider._();

/// The log export and share sheet; widget tests replace it, since file and
/// plugin calls never end in the simulated clock.
// keepAlive: stateless service.

final class LogSharerProvider
    extends $FunctionalProvider<ShareLog, ShareLog, ShareLog>
    with $Provider<ShareLog> {
  /// The log export and share sheet; widget tests replace it, since file and
  /// plugin calls never end in the simulated clock.
  // keepAlive: stateless service.
  LogSharerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'logSharerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$logSharerHash();

  @$internal
  @override
  $ProviderElement<ShareLog> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ShareLog create(Ref ref) {
    return logSharer(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ShareLog value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ShareLog>(value),
    );
  }
}

String _$logSharerHash() => r'd4e1dabb63e07c0569b41fb7ecea0c4466eeaf4d';
