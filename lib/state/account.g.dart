// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'account.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The account API of the signed-in user, or null when signed out.
///
/// Every account-scoped provider starts from this one: it watches
/// [accountKeyProvider], so signing out or switching account rebuilds (and
/// empties) all of them, with no invalidation list to maintain.

@ProviderFor(accountApi)
final accountApiProvider = AccountApiProvider._();

/// The account API of the signed-in user, or null when signed out.
///
/// Every account-scoped provider starts from this one: it watches
/// [accountKeyProvider], so signing out or switching account rebuilds (and
/// empties) all of them, with no invalidation list to maintain.

final class AccountApiProvider
    extends $FunctionalProvider<AccountApi?, AccountApi?, AccountApi?>
    with $Provider<AccountApi?> {
  /// The account API of the signed-in user, or null when signed out.
  ///
  /// Every account-scoped provider starts from this one: it watches
  /// [accountKeyProvider], so signing out or switching account rebuilds (and
  /// empties) all of them, with no invalidation list to maintain.
  AccountApiProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'accountApiProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$accountApiHash();

  @$internal
  @override
  $ProviderElement<AccountApi?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AccountApi? create(Ref ref) {
    return accountApi(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AccountApi? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AccountApi?>(value),
    );
  }
}

String _$accountApiHash() => r'bb29f18fdae1e859468c3e88cff95a98c1b988e6';

/// The profile of the signed-in user. Null when signed out.

@ProviderFor(accountProfile)
final accountProfileProvider = AccountProfileProvider._();

/// The profile of the signed-in user. Null when signed out.

final class AccountProfileProvider
    extends
        $FunctionalProvider<AsyncValue<Account?>, Account?, FutureOr<Account?>>
    with $FutureModifier<Account?>, $FutureProvider<Account?> {
  /// The profile of the signed-in user. Null when signed out.
  AccountProfileProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'accountProfileProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$accountProfileHash();

  @$internal
  @override
  $FutureProviderElement<Account?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Account?> create(Ref ref) {
    return accountProfile(ref);
  }
}

String _$accountProfileHash() => r'21453fb73a5ddcf4beda117f54dfd2fd680ab179';
