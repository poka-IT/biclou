// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'group_ride.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// What can pay for a friend's bike now. Null when signed out.

@ProviderFor(friendTicketView)
final friendTicketViewProvider = FriendTicketViewFamily._();

/// What can pay for a friend's bike now. Null when signed out.

final class FriendTicketViewProvider
    extends
        $FunctionalProvider<
          AsyncValue<FriendTicket?>,
          FriendTicket?,
          FutureOr<FriendTicket?>
        >
    with $FutureModifier<FriendTicket?>, $FutureProvider<FriendTicket?> {
  /// What can pay for a friend's bike now. Null when signed out.
  FriendTicketViewProvider._({
    required FriendTicketViewFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'friendTicketViewProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$friendTicketViewHash();

  @override
  String toString() {
    return r'friendTicketViewProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<FriendTicket?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<FriendTicket?> create(Ref ref) {
    final argument = this.argument as String;
    return friendTicketView(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is FriendTicketViewProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$friendTicketViewHash() => r'eaa021dd7cd3cc58b0d405996832e1ec92e199c7';

/// What can pay for a friend's bike now. Null when signed out.

final class FriendTicketViewFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<FriendTicket?>, String> {
  FriendTicketViewFamily._()
    : super(
        retry: null,
        name: r'friendTicketViewProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// What can pay for a friend's bike now. Null when signed out.

  FriendTicketViewProvider call(String contract) =>
      FriendTicketViewProvider._(argument: contract, from: this);

  @override
  String toString() => r'friendTicketViewProvider';
}

/// "Inviter un ami" with points, as the official app does it (DC §5.8,
/// docs/api.md §6.7): `rewards/consume/promocode` debits the points and
/// returns a code, offer and badge, then `SHORT_TERM_SUBSCRIPTION_V2` with
/// that code puts a one-trip ticket on the account, which releases the
/// friend's bike. Each write is sent once; nothing is resent.

@ProviderFor(FriendPointsTicket)
final friendPointsTicketProvider = FriendPointsTicketProvider._();

/// "Inviter un ami" with points, as the official app does it (DC §5.8,
/// docs/api.md §6.7): `rewards/consume/promocode` debits the points and
/// returns a code, offer and badge, then `SHORT_TERM_SUBSCRIPTION_V2` with
/// that code puts a one-trip ticket on the account, which releases the
/// friend's bike. Each write is sent once; nothing is resent.
final class FriendPointsTicketProvider
    extends $NotifierProvider<FriendPointsTicket, FriendPoints> {
  /// "Inviter un ami" with points, as the official app does it (DC §5.8,
  /// docs/api.md §6.7): `rewards/consume/promocode` debits the points and
  /// returns a code, offer and badge, then `SHORT_TERM_SUBSCRIPTION_V2` with
  /// that code puts a one-trip ticket on the account, which releases the
  /// friend's bike. Each write is sent once; nothing is resent.
  FriendPointsTicketProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'friendPointsTicketProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$friendPointsTicketHash();

  @$internal
  @override
  FriendPointsTicket create() => FriendPointsTicket();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FriendPoints value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FriendPoints>(value),
    );
  }
}

String _$friendPointsTicketHash() =>
    r'7a75e0f2613761ca4d5ed38d47d951f5a1a29a21';

/// "Inviter un ami" with points, as the official app does it (DC §5.8,
/// docs/api.md §6.7): `rewards/consume/promocode` debits the points and
/// returns a code, offer and badge, then `SHORT_TERM_SUBSCRIPTION_V2` with
/// that code puts a one-trip ticket on the account, which releases the
/// friend's bike. Each write is sent once; nothing is resent.

abstract class _$FriendPointsTicket extends $Notifier<FriendPoints> {
  FriendPoints build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<FriendPoints, FriendPoints>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<FriendPoints, FriendPoints>,
              FriendPoints,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
