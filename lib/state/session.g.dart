// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'session.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The session, app-wide, mirrored from the [IdentityStore]. The logic
/// (login, account id, persistence) lives in [SignInService]; this notifier
/// only exposes it to the UI.
// keepAlive: the session lives as long as the process.

@ProviderFor(SessionController)
final sessionControllerProvider = SessionControllerProvider._();

/// The session, app-wide, mirrored from the [IdentityStore]. The logic
/// (login, account id, persistence) lives in [SignInService]; this notifier
/// only exposes it to the UI.
// keepAlive: the session lives as long as the process.
final class SessionControllerProvider
    extends $NotifierProvider<SessionController, Session> {
  /// The session, app-wide, mirrored from the [IdentityStore]. The logic
  /// (login, account id, persistence) lives in [SignInService]; this notifier
  /// only exposes it to the UI.
  // keepAlive: the session lives as long as the process.
  SessionControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sessionControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sessionControllerHash();

  @$internal
  @override
  SessionController create() => SessionController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Session value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Session>(value),
    );
  }
}

String _$sessionControllerHash() => r'94e8c25130064bc3f980a38eaed029d78d94f0d9';

/// The session, app-wide, mirrored from the [IdentityStore]. The logic
/// (login, account id, persistence) lives in [SignInService]; this notifier
/// only exposes it to the UI.
// keepAlive: the session lives as long as the process.

abstract class _$SessionController extends $Notifier<Session> {
  Session build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<Session, Session>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Session, Session>,
              Session,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The signed-in account, or null. Account-scoped providers watch this,
/// never the session itself, so that a token renewal does not rebuild them,
/// and signing out or switching account resets them all with no manual
/// invalidation list to maintain.

@ProviderFor(accountKey)
final accountKeyProvider = AccountKeyProvider._();

/// The signed-in account, or null. Account-scoped providers watch this,
/// never the session itself, so that a token renewal does not rebuild them,
/// and signing out or switching account resets them all with no manual
/// invalidation list to maintain.

final class AccountKeyProvider
    extends
        $FunctionalProvider<
          ({String accountId, String contract})?,
          ({String accountId, String contract})?,
          ({String accountId, String contract})?
        >
    with $Provider<({String accountId, String contract})?> {
  /// The signed-in account, or null. Account-scoped providers watch this,
  /// never the session itself, so that a token renewal does not rebuild them,
  /// and signing out or switching account resets them all with no manual
  /// invalidation list to maintain.
  AccountKeyProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'accountKeyProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$accountKeyHash();

  @$internal
  @override
  $ProviderElement<({String accountId, String contract})?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ({String accountId, String contract})? create(Ref ref) {
    return accountKey(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(({String accountId, String contract})? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride:
          $SyncValueProvider<({String accountId, String contract})?>(value),
    );
  }
}

String _$accountKeyHash() => r'dc9eac2e4ccf782dbfd9d3ca59d3e503ba499a9b';
