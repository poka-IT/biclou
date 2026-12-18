// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ride.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The subscriptions that can unlock or book a bike (docs/api.md §6.1 step
/// 3). Null when signed out.

@ProviderFor(rideSubscriptions)
final rideSubscriptionsProvider = RideSubscriptionsProvider._();

/// The subscriptions that can unlock or book a bike (docs/api.md §6.1 step
/// 3). Null when signed out.

final class RideSubscriptionsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Subscription>?>,
          List<Subscription>?,
          FutureOr<List<Subscription>?>
        >
    with
        $FutureModifier<List<Subscription>?>,
        $FutureProvider<List<Subscription>?> {
  /// The subscriptions that can unlock or book a bike (docs/api.md §6.1 step
  /// 3). Null when signed out.
  RideSubscriptionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'rideSubscriptionsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$rideSubscriptionsHash();

  @$internal
  @override
  $FutureProviderElement<List<Subscription>?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<Subscription>?> create(Ref ref) {
    return rideSubscriptions(ref);
  }
}

String _$rideSubscriptionsHash() => r'4479250bd0cd3634aa1dc1eb685cec32059d56f7';

/// The trips in progress on the account, the user's and their friends'
/// (one account may ride several bikes, docs/api.md §6.7), polled while
/// listened to: in front, every [ridePollPeriod] during a ride, every
/// [idlePollPeriod] otherwise (a ride started with a card at the dock shows
/// up too); in the background at [ongoingPollPeriod]'s slower pace;
/// [failedPollPeriod] after a failure (docs/api.md §6.3). Null when signed
/// out. The ride alerts (lib/state/ride_alerts.dart) listen to it for the
/// whole session.
///
/// The timer is armed after the answer, since its period depends on it;
/// requests never overlap and the previous value stays shown meanwhile.

@ProviderFor(OngoingRides)
final ongoingRidesProvider = OngoingRidesProvider._();

/// The trips in progress on the account, the user's and their friends'
/// (one account may ride several bikes, docs/api.md §6.7), polled while
/// listened to: in front, every [ridePollPeriod] during a ride, every
/// [idlePollPeriod] otherwise (a ride started with a card at the dock shows
/// up too); in the background at [ongoingPollPeriod]'s slower pace;
/// [failedPollPeriod] after a failure (docs/api.md §6.3). Null when signed
/// out. The ride alerts (lib/state/ride_alerts.dart) listen to it for the
/// whole session.
///
/// The timer is armed after the answer, since its period depends on it;
/// requests never overlap and the previous value stays shown meanwhile.
final class OngoingRidesProvider
    extends $AsyncNotifierProvider<OngoingRides, List<OngoingTrip>?> {
  /// The trips in progress on the account, the user's and their friends'
  /// (one account may ride several bikes, docs/api.md §6.7), polled while
  /// listened to: in front, every [ridePollPeriod] during a ride, every
  /// [idlePollPeriod] otherwise (a ride started with a card at the dock shows
  /// up too); in the background at [ongoingPollPeriod]'s slower pace;
  /// [failedPollPeriod] after a failure (docs/api.md §6.3). Null when signed
  /// out. The ride alerts (lib/state/ride_alerts.dart) listen to it for the
  /// whole session.
  ///
  /// The timer is armed after the answer, since its period depends on it;
  /// requests never overlap and the previous value stays shown meanwhile.
  OngoingRidesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'ongoingRidesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$ongoingRidesHash();

  @$internal
  @override
  OngoingRides create() => OngoingRides();
}

String _$ongoingRidesHash() => r'c82bb0ed27ff2586d7240001da0f977389f8c580';

/// The trips in progress on the account, the user's and their friends'
/// (one account may ride several bikes, docs/api.md §6.7), polled while
/// listened to: in front, every [ridePollPeriod] during a ride, every
/// [idlePollPeriod] otherwise (a ride started with a card at the dock shows
/// up too); in the background at [ongoingPollPeriod]'s slower pace;
/// [failedPollPeriod] after a failure (docs/api.md §6.3). Null when signed
/// out. The ride alerts (lib/state/ride_alerts.dart) listen to it for the
/// whole session.
///
/// The timer is armed after the answer, since its period depends on it;
/// requests never overlap and the previous value stays shown meanwhile.

abstract class _$OngoingRides extends $AsyncNotifier<List<OngoingTrip>?> {
  FutureOr<List<OngoingTrip>?> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<List<OngoingTrip>?>, List<OngoingTrip>?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<List<OngoingTrip>?>, List<OngoingTrip>?>,
              AsyncValue<List<OngoingTrip>?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The trip the ride screens follow: the latest started of
/// [ongoingRides]. Null when signed out or not riding.

@ProviderFor(currentRide)
final currentRideProvider = CurrentRideProvider._();

/// The trip the ride screens follow: the latest started of
/// [ongoingRides]. Null when signed out or not riding.

final class CurrentRideProvider
    extends
        $FunctionalProvider<
          AsyncValue<OngoingTrip?>,
          OngoingTrip?,
          FutureOr<OngoingTrip?>
        >
    with $FutureModifier<OngoingTrip?>, $FutureProvider<OngoingTrip?> {
  /// The trip the ride screens follow: the latest started of
  /// [ongoingRides]. Null when signed out or not riding.
  CurrentRideProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'currentRideProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$currentRideHash();

  @$internal
  @override
  $FutureProviderElement<OngoingTrip?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<OngoingTrip?> create(Ref ref) {
    return currentRide(ref);
  }
}

String _$currentRideHash() => r'4be3caa0f5329cf2f39e31f4a851e2be1795d710';

/// The account's running booking, or null. Bookings only exist in the
/// contracts that declare `bike.booking.duration`; the caller passes that
/// fact so that other cities cost no request. Re-read when it ends;
/// invalidated after a booking or an unlock of this app.

@ProviderFor(rideBooking)
final rideBookingProvider = RideBookingFamily._();

/// The account's running booking, or null. Bookings only exist in the
/// contracts that declare `bike.booking.duration`; the caller passes that
/// fact so that other cities cost no request. Re-read when it ends;
/// invalidated after a booking or an unlock of this app.

final class RideBookingProvider
    extends
        $FunctionalProvider<AsyncValue<Booking?>, Booking?, FutureOr<Booking?>>
    with $FutureModifier<Booking?>, $FutureProvider<Booking?> {
  /// The account's running booking, or null. Bookings only exist in the
  /// contracts that declare `bike.booking.duration`; the caller passes that
  /// fact so that other cities cost no request. Re-read when it ends;
  /// invalidated after a booking or an unlock of this app.
  RideBookingProvider._({
    required RideBookingFamily super.from,
    required bool super.argument,
  }) : super(
         retry: null,
         name: r'rideBookingProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$rideBookingHash();

  @override
  String toString() {
    return r'rideBookingProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<Booking?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Booking?> create(Ref ref) {
    final argument = this.argument as bool;
    return rideBooking(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is RideBookingProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$rideBookingHash() => r'538ea3b5e77c177c3559a5300c86a17d4e843c6f';

/// The account's running booking, or null. Bookings only exist in the
/// contracts that declare `bike.booking.duration`; the caller passes that
/// fact so that other cities cost no request. Re-read when it ends;
/// invalidated after a booking or an unlock of this app.

final class RideBookingFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<Booking?>, bool> {
  RideBookingFamily._()
    : super(
        retry: null,
        name: r'rideBookingProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The account's running booking, or null. Bookings only exist in the
  /// contracts that declare `bike.booking.duration`; the caller passes that
  /// fact so that other cities cost no request. Re-read when it ends;
  /// invalidated after a booking or an unlock of this app.

  RideBookingProvider call(bool offered) =>
      RideBookingProvider._(argument: offered, from: this);

  @override
  String toString() => r'rideBookingProvider';
}

/// Points balance of the account (the booking price is in points). Null
/// when signed out.

@ProviderFor(rideRewardsBalance)
final rideRewardsBalanceProvider = RideRewardsBalanceProvider._();

/// Points balance of the account (the booking price is in points). Null
/// when signed out.

final class RideRewardsBalanceProvider
    extends
        $FunctionalProvider<
          AsyncValue<RewardsBalance?>,
          RewardsBalance?,
          FutureOr<RewardsBalance?>
        >
    with $FutureModifier<RewardsBalance?>, $FutureProvider<RewardsBalance?> {
  /// Points balance of the account (the booking price is in points). Null
  /// when signed out.
  RideRewardsBalanceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'rideRewardsBalanceProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$rideRewardsBalanceHash();

  @$internal
  @override
  $FutureProviderElement<RewardsBalance?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<RewardsBalance?> create(Ref ref) {
    return rideRewardsBalance(ref);
  }
}

String _$rideRewardsBalanceHash() =>
    r'f2cbb03b52eff14d656a443c17b0e5622b4a2eb3';

/// The points programme of [contract]: booking price, rating reward.

@ProviderFor(rideRewardsRules)
final rideRewardsRulesProvider = RideRewardsRulesFamily._();

/// The points programme of [contract]: booking price, rating reward.

final class RideRewardsRulesProvider
    extends
        $FunctionalProvider<
          AsyncValue<RewardsConfiguration>,
          RewardsConfiguration,
          FutureOr<RewardsConfiguration>
        >
    with
        $FutureModifier<RewardsConfiguration>,
        $FutureProvider<RewardsConfiguration> {
  /// The points programme of [contract]: booking price, rating reward.
  RideRewardsRulesProvider._({
    required RideRewardsRulesFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'rideRewardsRulesProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$rideRewardsRulesHash();

  @override
  String toString() {
    return r'rideRewardsRulesProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<RewardsConfiguration> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<RewardsConfiguration> create(Ref ref) {
    final argument = this.argument as String;
    return rideRewardsRules(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is RideRewardsRulesProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$rideRewardsRulesHash() => r'af5c36ddddc2dd414faecf2dfe605ee79b5db7fe';

/// The points programme of [contract]: booking price, rating reward.

final class RideRewardsRulesFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<RewardsConfiguration>, String> {
  RideRewardsRulesFamily._()
    : super(
        retry: null,
        name: r'rideRewardsRulesProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The points programme of [contract]: booking price, rating reward.

  RideRewardsRulesProvider call(String contract) =>
      RideRewardsRulesProvider._(argument: contract, from: this);

  @override
  String toString() => r'rideRewardsRulesProvider';
}

/// "Je déconseille" reasons of [contract] (docs/api.md §6.4).

@ProviderFor(rideDefectGroups)
final rideDefectGroupsProvider = RideDefectGroupsFamily._();

/// "Je déconseille" reasons of [contract] (docs/api.md §6.4).

final class RideDefectGroupsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<DefectTypeGroup>>,
          List<DefectTypeGroup>,
          FutureOr<List<DefectTypeGroup>>
        >
    with
        $FutureModifier<List<DefectTypeGroup>>,
        $FutureProvider<List<DefectTypeGroup>> {
  /// "Je déconseille" reasons of [contract] (docs/api.md §6.4).
  RideDefectGroupsProvider._({
    required RideDefectGroupsFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'rideDefectGroupsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$rideDefectGroupsHash();

  @override
  String toString() {
    return r'rideDefectGroupsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<DefectTypeGroup>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<DefectTypeGroup>> create(Ref ref) {
    final argument = this.argument as String;
    return rideDefectGroups(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is RideDefectGroupsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$rideDefectGroupsHash() => r'c82f58b69c3bbc62671af6912d5d62b5d47990af';

/// "Je déconseille" reasons of [contract] (docs/api.md §6.4).

final class RideDefectGroupsFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<DefectTypeGroup>>, String> {
  RideDefectGroupsFamily._()
    : super(
        retry: null,
        name: r'rideDefectGroupsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// "Je déconseille" reasons of [contract] (docs/api.md §6.4).

  RideDefectGroupsProvider call(String contract) =>
      RideDefectGroupsProvider._(argument: contract, from: this);

  @override
  String toString() => r'rideDefectGroupsProvider';
}

/// The offers of [contract] by id, to name a subscription by its offer.

@ProviderFor(rideOffers)
final rideOffersProvider = RideOffersFamily._();

/// The offers of [contract] by id, to name a subscription by its offer.

final class RideOffersProvider
    extends
        $FunctionalProvider<
          AsyncValue<Map<int, Offer>>,
          Map<int, Offer>,
          FutureOr<Map<int, Offer>>
        >
    with $FutureModifier<Map<int, Offer>>, $FutureProvider<Map<int, Offer>> {
  /// The offers of [contract] by id, to name a subscription by its offer.
  RideOffersProvider._({
    required RideOffersFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'rideOffersProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$rideOffersHash();

  @override
  String toString() {
    return r'rideOffersProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<Map<int, Offer>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<Map<int, Offer>> create(Ref ref) {
    final argument = this.argument as String;
    return rideOffers(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is RideOffersProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$rideOffersHash() => r'1859fc7c4dc6390b3471c02e12ccdb7cd1fc509f';

/// The offers of [contract] by id, to name a subscription by its offer.

final class RideOffersFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<Map<int, Offer>>, String> {
  RideOffersFamily._()
    : super(
        retry: null,
        name: r'rideOffersProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The offers of [contract] by id, to name a subscription by its offer.

  RideOffersProvider call(String contract) =>
      RideOffersProvider._(argument: contract, from: this);

  @override
  String toString() => r'rideOffersProvider';
}

/// The last trip when it can still be rated (docs/api.md §6.4) and its
/// invitation was not closed on the map ([dismiss]), else null. Read once,
/// again when a followed ride ends, and dropped when the 3-hour window
/// closes: by a timer, and on the way back to the front, since the timer
/// may not have fired out of the front (an invitation still shown 16 min
/// after its window, 2026-12-16).

@ProviderFor(RideRatingInvitation)
final rideRatingInvitationProvider = RideRatingInvitationProvider._();

/// The last trip when it can still be rated (docs/api.md §6.4) and its
/// invitation was not closed on the map ([dismiss]), else null. Read once,
/// again when a followed ride ends, and dropped when the 3-hour window
/// closes: by a timer, and on the way back to the front, since the timer
/// may not have fired out of the front (an invitation still shown 16 min
/// after its window, 2026-12-16).
final class RideRatingInvitationProvider
    extends $AsyncNotifierProvider<RideRatingInvitation, Trip?> {
  /// The last trip when it can still be rated (docs/api.md §6.4) and its
  /// invitation was not closed on the map ([dismiss]), else null. Read once,
  /// again when a followed ride ends, and dropped when the 3-hour window
  /// closes: by a timer, and on the way back to the front, since the timer
  /// may not have fired out of the front (an invitation still shown 16 min
  /// after its window, 2026-12-16).
  RideRatingInvitationProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'rideRatingInvitationProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$rideRatingInvitationHash();

  @$internal
  @override
  RideRatingInvitation create() => RideRatingInvitation();
}

String _$rideRatingInvitationHash() =>
    r'ef241bcf1b43644bd96ada9a11938c641ee5d69a';

/// The last trip when it can still be rated (docs/api.md §6.4) and its
/// invitation was not closed on the map ([dismiss]), else null. Read once,
/// again when a followed ride ends, and dropped when the 3-hour window
/// closes: by a timer, and on the way back to the front, since the timer
/// may not have fired out of the front (an invitation still shown 16 min
/// after its window, 2026-12-16).

abstract class _$RideRatingInvitation extends $AsyncNotifier<Trip?> {
  FutureOr<Trip?> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<Trip?>, Trip?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<Trip?>, Trip?>,
              AsyncValue<Trip?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// A trip that just left `trips/ongoing`, looked up in the history: read
/// every [rideEndHistoryRetry] until it appears, for [rideEndHistoryWait]
/// at most (docs/api.md §6.3).

@ProviderFor(EndedTrip)
final endedTripProvider = EndedTripFamily._();

/// A trip that just left `trips/ongoing`, looked up in the history: read
/// every [rideEndHistoryRetry] until it appears, for [rideEndHistoryWait]
/// at most (docs/api.md §6.3).
final class EndedTripProvider
    extends $AsyncNotifierProvider<EndedTrip, EndedTripLookup> {
  /// A trip that just left `trips/ongoing`, looked up in the history: read
  /// every [rideEndHistoryRetry] until it appears, for [rideEndHistoryWait]
  /// at most (docs/api.md §6.3).
  EndedTripProvider._({
    required EndedTripFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'endedTripProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$endedTripHash();

  @override
  String toString() {
    return r'endedTripProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  EndedTrip create() => EndedTrip();

  @override
  bool operator ==(Object other) {
    return other is EndedTripProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$endedTripHash() => r'c5b81733bdb37674aac3a060ec50adc05b65406b';

/// A trip that just left `trips/ongoing`, looked up in the history: read
/// every [rideEndHistoryRetry] until it appears, for [rideEndHistoryWait]
/// at most (docs/api.md §6.3).

final class EndedTripFamily extends $Family
    with
        $ClassFamilyOverride<
          EndedTrip,
          AsyncValue<EndedTripLookup>,
          EndedTripLookup,
          FutureOr<EndedTripLookup>,
          String
        > {
  EndedTripFamily._()
    : super(
        retry: null,
        name: r'endedTripProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// A trip that just left `trips/ongoing`, looked up in the history: read
  /// every [rideEndHistoryRetry] until it appears, for [rideEndHistoryWait]
  /// at most (docs/api.md §6.3).

  EndedTripProvider call(String tripId) =>
      EndedTripProvider._(argument: tripId, from: this);

  @override
  String toString() => r'endedTripProvider';
}

/// A trip that just left `trips/ongoing`, looked up in the history: read
/// every [rideEndHistoryRetry] until it appears, for [rideEndHistoryWait]
/// at most (docs/api.md §6.3).

abstract class _$EndedTrip extends $AsyncNotifier<EndedTripLookup> {
  late final _$args = ref.$arg as String;
  String get tripId => _$args;

  FutureOr<EndedTripLookup> build(String tripId);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<EndedTripLookup>, EndedTripLookup>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<EndedTripLookup>, EndedTripLookup>,
              AsyncValue<EndedTripLookup>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}
