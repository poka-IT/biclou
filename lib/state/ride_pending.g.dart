// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ride_pending.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The writes of the signed-in account sent without a known outcome
/// (docs/api.md §4.4), mirrored from the preference `writes.pending`. The
/// unlock and booking controllers are its only writers: each change is
/// applied in memory first, synchronously, so that a second tap in the
/// same frame already sees it, then saved.
///
/// The controllers listen to it, so it lives as long as one of them does
/// (and they hold themselves alive while a write is in flight). Without
/// them, it is rebuilt from the preference, which then holds every change.

@ProviderFor(RidePendingWrites)
final ridePendingWritesProvider = RidePendingWritesProvider._();

/// The writes of the signed-in account sent without a known outcome
/// (docs/api.md §4.4), mirrored from the preference `writes.pending`. The
/// unlock and booking controllers are its only writers: each change is
/// applied in memory first, synchronously, so that a second tap in the
/// same frame already sees it, then saved.
///
/// The controllers listen to it, so it lives as long as one of them does
/// (and they hold themselves alive while a write is in flight). Without
/// them, it is rebuilt from the preference, which then holds every change.
final class RidePendingWritesProvider
    extends $NotifierProvider<RidePendingWrites, List<PendingWrite>> {
  /// The writes of the signed-in account sent without a known outcome
  /// (docs/api.md §4.4), mirrored from the preference `writes.pending`. The
  /// unlock and booking controllers are its only writers: each change is
  /// applied in memory first, synchronously, so that a second tap in the
  /// same frame already sees it, then saved.
  ///
  /// The controllers listen to it, so it lives as long as one of them does
  /// (and they hold themselves alive while a write is in flight). Without
  /// them, it is rebuilt from the preference, which then holds every change.
  RidePendingWritesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'ridePendingWritesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$ridePendingWritesHash();

  @$internal
  @override
  RidePendingWrites create() => RidePendingWrites();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<PendingWrite> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<PendingWrite>>(value),
    );
  }
}

String _$ridePendingWritesHash() => r'e1a9edd8616c8f8f2ae92dcac82e3498db1aa5bc';

/// The writes of the signed-in account sent without a known outcome
/// (docs/api.md §4.4), mirrored from the preference `writes.pending`. The
/// unlock and booking controllers are its only writers: each change is
/// applied in memory first, synchronously, so that a second tap in the
/// same frame already sees it, then saved.
///
/// The controllers listen to it, so it lives as long as one of them does
/// (and they hold themselves alive while a write is in flight). Without
/// them, it is rebuilt from the preference, which then holds every change.

abstract class _$RidePendingWrites extends $Notifier<List<PendingWrite>> {
  List<PendingWrite> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<List<PendingWrite>, List<PendingWrite>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<PendingWrite>, List<PendingWrite>>,
              List<PendingWrite>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
