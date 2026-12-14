// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ride_unlock.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// When this app last sent an unlock, and for which account.
// keepAlive: the server's lock outlives the unlock screen.

@ProviderFor(LastUnlockSent)
final lastUnlockSentProvider = LastUnlockSentProvider._();

/// When this app last sent an unlock, and for which account.
// keepAlive: the server's lock outlives the unlock screen.
final class LastUnlockSentProvider
    extends
        $NotifierProvider<LastUnlockSent, ({String accountId, DateTime at})?> {
  /// When this app last sent an unlock, and for which account.
  // keepAlive: the server's lock outlives the unlock screen.
  LastUnlockSentProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'lastUnlockSentProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$lastUnlockSentHash();

  @$internal
  @override
  LastUnlockSent create() => LastUnlockSent();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(({String accountId, DateTime at})? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<({String accountId, DateTime at})?>(
        value,
      ),
    );
  }
}

String _$lastUnlockSentHash() => r'dbca1ad9bc64f18e651f1d3444fbce194c97917d';

/// When this app last sent an unlock, and for which account.
// keepAlive: the server's lock outlives the unlock screen.

abstract class _$LastUnlockSent
    extends $Notifier<({String accountId, DateTime at})?> {
  ({String accountId, DateTime at})? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              ({String accountId, DateTime at})?,
              ({String accountId, DateTime at})?
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                ({String accountId, DateTime at})?,
                ({String accountId, DateTime at})?
              >,
              ({String accountId, DateTime at})?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Until when the server refuses another unlock of the signed-in account
/// (docs/api.md §6.1 step 9), which a group rental counts down to.

@ProviderFor(unlockLockedUntil)
final unlockLockedUntilProvider = UnlockLockedUntilProvider._();

/// Until when the server refuses another unlock of the signed-in account
/// (docs/api.md §6.1 step 9), which a group rental counts down to.

final class UnlockLockedUntilProvider
    extends $FunctionalProvider<DateTime?, DateTime?, DateTime?>
    with $Provider<DateTime?> {
  /// Until when the server refuses another unlock of the signed-in account
  /// (docs/api.md §6.1 step 9), which a group rental counts down to.
  UnlockLockedUntilProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'unlockLockedUntilProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$unlockLockedUntilHash();

  @$internal
  @override
  $ProviderElement<DateTime?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  DateTime? create(Ref ref) {
    return unlockLockedUntil(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DateTime? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DateTime?>(value),
    );
  }
}

String _$unlockLockedUntilHash() => r'1fc288c613cb4e877d7880e12dcf47ba3cd6baf8';

/// The unlock of the signed-in account: sends once, then follows the
/// outcome to a certainty (docs/api.md §4.3, §4.4, §6.1).
///
/// - Before sending, a [PendingWrite] is saved; if that fails, nothing is
///   sent. While the record exists, no other unlock of the account leaves.
/// - `OK`: the dock released the bike; the trips are read to see the ride
///   start (or, 95 s after the answer, that the bike was not pulled).
/// - A certain failure clears the record.
/// - An uncertain one keeps it, and the trips are read on the schedule of
///   [UnlockVerifier] until a verdict, never resending.
/// - After a restart, a record found at build is verified the same way.
///
/// The verification holds the provider alive until it settles, or for
/// [_holdFor] at most; after that it goes on while a screen (the unlock
/// screen, the ride banner) listens.

@ProviderFor(UnlockController)
final unlockControllerProvider = UnlockControllerProvider._();

/// The unlock of the signed-in account: sends once, then follows the
/// outcome to a certainty (docs/api.md §4.3, §4.4, §6.1).
///
/// - Before sending, a [PendingWrite] is saved; if that fails, nothing is
///   sent. While the record exists, no other unlock of the account leaves.
/// - `OK`: the dock released the bike; the trips are read to see the ride
///   start (or, 95 s after the answer, that the bike was not pulled).
/// - A certain failure clears the record.
/// - An uncertain one keeps it, and the trips are read on the schedule of
///   [UnlockVerifier] until a verdict, never resending.
/// - After a restart, a record found at build is verified the same way.
///
/// The verification holds the provider alive until it settles, or for
/// [_holdFor] at most; after that it goes on while a screen (the unlock
/// screen, the ride banner) listens.
final class UnlockControllerProvider
    extends $NotifierProvider<UnlockController, UnlockFlow> {
  /// The unlock of the signed-in account: sends once, then follows the
  /// outcome to a certainty (docs/api.md §4.3, §4.4, §6.1).
  ///
  /// - Before sending, a [PendingWrite] is saved; if that fails, nothing is
  ///   sent. While the record exists, no other unlock of the account leaves.
  /// - `OK`: the dock released the bike; the trips are read to see the ride
  ///   start (or, 95 s after the answer, that the bike was not pulled).
  /// - A certain failure clears the record.
  /// - An uncertain one keeps it, and the trips are read on the schedule of
  ///   [UnlockVerifier] until a verdict, never resending.
  /// - After a restart, a record found at build is verified the same way.
  ///
  /// The verification holds the provider alive until it settles, or for
  /// [_holdFor] at most; after that it goes on while a screen (the unlock
  /// screen, the ride banner) listens.
  UnlockControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'unlockControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$unlockControllerHash();

  @$internal
  @override
  UnlockController create() => UnlockController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(UnlockFlow value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<UnlockFlow>(value),
    );
  }
}

String _$unlockControllerHash() => r'649b7c2eabc78cf7d74dd6d6285e48ac25dca147';

/// The unlock of the signed-in account: sends once, then follows the
/// outcome to a certainty (docs/api.md §4.3, §4.4, §6.1).
///
/// - Before sending, a [PendingWrite] is saved; if that fails, nothing is
///   sent. While the record exists, no other unlock of the account leaves.
/// - `OK`: the dock released the bike; the trips are read to see the ride
///   start (or, 95 s after the answer, that the bike was not pulled).
/// - A certain failure clears the record.
/// - An uncertain one keeps it, and the trips are read on the schedule of
///   [UnlockVerifier] until a verdict, never resending.
/// - After a restart, a record found at build is verified the same way.
///
/// The verification holds the provider alive until it settles, or for
/// [_holdFor] at most; after that it goes on while a screen (the unlock
/// screen, the ride banner) listens.

abstract class _$UnlockController extends $Notifier<UnlockFlow> {
  UnlockFlow build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<UnlockFlow, UnlockFlow>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<UnlockFlow, UnlockFlow>,
              UnlockFlow,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
