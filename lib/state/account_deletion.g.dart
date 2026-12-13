// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'account_deletion.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The deletion service of [account]'s city.

@ProviderFor(accountDeletionService)
final accountDeletionServiceProvider = AccountDeletionServiceFamily._();

/// The deletion service of [account]'s city.

final class AccountDeletionServiceProvider
    extends
        $FunctionalProvider<AccountDeletion, AccountDeletion, AccountDeletion>
    with $Provider<AccountDeletion> {
  /// The deletion service of [account]'s city.
  AccountDeletionServiceProvider._({
    required AccountDeletionServiceFamily super.from,
    required CityAccount super.argument,
  }) : super(
         retry: null,
         name: r'accountDeletionServiceProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$accountDeletionServiceHash();

  @override
  String toString() {
    return r'accountDeletionServiceProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<AccountDeletion> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AccountDeletion create(Ref ref) {
    final argument = this.argument as CityAccount;
    return accountDeletionService(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AccountDeletion value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AccountDeletion>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is AccountDeletionServiceProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$accountDeletionServiceHash() =>
    r'85da90ac6906c256908a4cc32259aea6b20c3aa8';

/// The deletion service of [account]'s city.

final class AccountDeletionServiceFamily extends $Family
    with $FunctionalFamilyOverride<AccountDeletion, CityAccount> {
  AccountDeletionServiceFamily._()
    : super(
        retry: null,
        name: r'accountDeletionServiceProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The deletion service of [account]'s city.

  AccountDeletionServiceProvider call(CityAccount account) =>
      AccountDeletionServiceProvider._(argument: account, from: this);

  @override
  String toString() => r'accountDeletionServiceProvider';
}

/// Deletes [account], from the confirmed request to its settled answer
/// (docs/api.md §6.6). Once the operator confirms, that city is signed out
/// here; the other cities keep their sessions.
///
/// Built on the account itself, not on the session on screen: the result
/// stays shown after the sign-out it causes.

@ProviderFor(AccountDeletionFlow)
final accountDeletionFlowProvider = AccountDeletionFlowFamily._();

/// Deletes [account], from the confirmed request to its settled answer
/// (docs/api.md §6.6). Once the operator confirms, that city is signed out
/// here; the other cities keep their sessions.
///
/// Built on the account itself, not on the session on screen: the result
/// stays shown after the sign-out it causes.
final class AccountDeletionFlowProvider
    extends $NotifierProvider<AccountDeletionFlow, DeletionProgress> {
  /// Deletes [account], from the confirmed request to its settled answer
  /// (docs/api.md §6.6). Once the operator confirms, that city is signed out
  /// here; the other cities keep their sessions.
  ///
  /// Built on the account itself, not on the session on screen: the result
  /// stays shown after the sign-out it causes.
  AccountDeletionFlowProvider._({
    required AccountDeletionFlowFamily super.from,
    required CityAccount super.argument,
  }) : super(
         retry: null,
         name: r'accountDeletionFlowProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$accountDeletionFlowHash();

  @override
  String toString() {
    return r'accountDeletionFlowProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  AccountDeletionFlow create() => AccountDeletionFlow();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DeletionProgress value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DeletionProgress>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is AccountDeletionFlowProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$accountDeletionFlowHash() =>
    r'b242c41fd9a7b11c0e72f91c570138d8497ff569';

/// Deletes [account], from the confirmed request to its settled answer
/// (docs/api.md §6.6). Once the operator confirms, that city is signed out
/// here; the other cities keep their sessions.
///
/// Built on the account itself, not on the session on screen: the result
/// stays shown after the sign-out it causes.

final class AccountDeletionFlowFamily extends $Family
    with
        $ClassFamilyOverride<
          AccountDeletionFlow,
          DeletionProgress,
          DeletionProgress,
          DeletionProgress,
          CityAccount
        > {
  AccountDeletionFlowFamily._()
    : super(
        retry: null,
        name: r'accountDeletionFlowProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Deletes [account], from the confirmed request to its settled answer
  /// (docs/api.md §6.6). Once the operator confirms, that city is signed out
  /// here; the other cities keep their sessions.
  ///
  /// Built on the account itself, not on the session on screen: the result
  /// stays shown after the sign-out it causes.

  AccountDeletionFlowProvider call(CityAccount account) =>
      AccountDeletionFlowProvider._(argument: account, from: this);

  @override
  String toString() => r'accountDeletionFlowProvider';
}

/// Deletes [account], from the confirmed request to its settled answer
/// (docs/api.md §6.6). Once the operator confirms, that city is signed out
/// here; the other cities keep their sessions.
///
/// Built on the account itself, not on the session on screen: the result
/// stays shown after the sign-out it causes.

abstract class _$AccountDeletionFlow extends $Notifier<DeletionProgress> {
  late final _$args = ref.$arg as CityAccount;
  CityAccount get account => _$args;

  DeletionProgress build(CityAccount account);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<DeletionProgress, DeletionProgress>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<DeletionProgress, DeletionProgress>,
              DeletionProgress,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}
