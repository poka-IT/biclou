// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'city_activity.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The account API of [contract]'s session, whichever city is on screen;
/// null when that city has no session. Its requests carry the identity of
/// [contract] only (`ApiClient` picks it from the path).

@ProviderFor(cityAccountApi)
final cityAccountApiProvider = CityAccountApiFamily._();

/// The account API of [contract]'s session, whichever city is on screen;
/// null when that city has no session. Its requests carry the identity of
/// [contract] only (`ApiClient` picks it from the path).

final class CityAccountApiProvider
    extends $FunctionalProvider<AccountApi?, AccountApi?, AccountApi?>
    with $Provider<AccountApi?> {
  /// The account API of [contract]'s session, whichever city is on screen;
  /// null when that city has no session. Its requests carry the identity of
  /// [contract] only (`ApiClient` picks it from the path).
  CityAccountApiProvider._({
    required CityAccountApiFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'cityAccountApiProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$cityAccountApiHash();

  @override
  String toString() {
    return r'cityAccountApiProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<AccountApi?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AccountApi? create(Ref ref) {
    final argument = this.argument as String;
    return cityAccountApi(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AccountApi? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AccountApi?>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is CityAccountApiProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$cityAccountApiHash() => r'750c83fcf7f88da1cac68fc382939c7e427ea390';

/// The account API of [contract]'s session, whichever city is on screen;
/// null when that city has no session. Its requests carry the identity of
/// [contract] only (`ApiClient` picks it from the path).

final class CityAccountApiFamily extends $Family
    with $FunctionalFamilyOverride<AccountApi?, String> {
  CityAccountApiFamily._()
    : super(
        retry: null,
        name: r'cityAccountApiProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The account API of [contract]'s session, whichever city is on screen;
  /// null when that city has no session. Its requests carry the identity of
  /// [contract] only (`ApiClient` picks it from the path).

  CityAccountApiProvider call(String contract) =>
      CityAccountApiProvider._(argument: contract, from: this);

  @override
  String toString() => r'cityAccountApiProvider';
}

/// What the account of [contract] has going on, read while listened, every
/// [idlePollPeriod] ([failedPollPeriod] after a failure). Null when that
/// city has no session or nothing is going on. Bookings are read only in
/// the contracts that offer them, and only when no ride is in progress.

@ProviderFor(cityAccountActivity)
final cityAccountActivityProvider = CityAccountActivityFamily._();

/// What the account of [contract] has going on, read while listened, every
/// [idlePollPeriod] ([failedPollPeriod] after a failure). Null when that
/// city has no session or nothing is going on. Bookings are read only in
/// the contracts that offer them, and only when no ride is in progress.

final class CityAccountActivityProvider
    extends
        $FunctionalProvider<
          AsyncValue<CityActivity?>,
          CityActivity?,
          FutureOr<CityActivity?>
        >
    with $FutureModifier<CityActivity?>, $FutureProvider<CityActivity?> {
  /// What the account of [contract] has going on, read while listened, every
  /// [idlePollPeriod] ([failedPollPeriod] after a failure). Null when that
  /// city has no session or nothing is going on. Bookings are read only in
  /// the contracts that offer them, and only when no ride is in progress.
  CityAccountActivityProvider._({
    required CityAccountActivityFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'cityAccountActivityProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$cityAccountActivityHash();

  @override
  String toString() {
    return r'cityAccountActivityProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<CityActivity?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<CityActivity?> create(Ref ref) {
    final argument = this.argument as String;
    return cityAccountActivity(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is CityAccountActivityProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$cityAccountActivityHash() =>
    r'd44d4d01ec17ba39de21aef05bc5a47b28d73875';

/// What the account of [contract] has going on, read while listened, every
/// [idlePollPeriod] ([failedPollPeriod] after a failure). Null when that
/// city has no session or nothing is going on. Bookings are read only in
/// the contracts that offer them, and only when no ride is in progress.

final class CityAccountActivityFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<CityActivity?>, String> {
  CityAccountActivityFamily._()
    : super(
        retry: null,
        name: r'cityAccountActivityProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// What the account of [contract] has going on, read while listened, every
  /// [idlePollPeriod] ([failedPollPeriod] after a failure). Null when that
  /// city has no session or nothing is going on. Bookings are read only in
  /// the contracts that offer them, and only when no ride is in progress.

  CityAccountActivityProvider call(String contract) =>
      CityAccountActivityProvider._(argument: contract, from: this);

  @override
  String toString() => r'cityAccountActivityProvider';
}

/// The other signed-in city with something going on, the strongest first
/// (`activityElsewhere`); null when none.

@ProviderFor(otherCityActivity)
final otherCityActivityProvider = OtherCityActivityProvider._();

/// The other signed-in city with something going on, the strongest first
/// (`activityElsewhere`); null when none.

final class OtherCityActivityProvider
    extends
        $FunctionalProvider<
          ({CityActivity activity, String contract})?,
          ({CityActivity activity, String contract})?,
          ({CityActivity activity, String contract})?
        >
    with $Provider<({CityActivity activity, String contract})?> {
  /// The other signed-in city with something going on, the strongest first
  /// (`activityElsewhere`); null when none.
  OtherCityActivityProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'otherCityActivityProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$otherCityActivityHash();

  @$internal
  @override
  $ProviderElement<({CityActivity activity, String contract})?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ({CityActivity activity, String contract})? create(Ref ref) {
    return otherCityActivity(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(
    ({CityActivity activity, String contract})? value,
  ) {
    return $ProviderOverride(
      origin: this,
      providerOverride:
          $SyncValueProvider<({CityActivity activity, String contract})?>(
            value,
          ),
    );
  }
}

String _$otherCityActivityHash() => r'15a180e19d9c8fff211f002769f2a05bd04b2dac';
