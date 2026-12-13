// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'session.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Every city's session, mirrored from the [IdentityStore]: one per city,
/// as many cities as the user wants. The logic (login, account id,
/// persistence, renewal) lives in [SignInService] and [IdentityStore];
/// this notifier exposes it to the UI and never holds a token.
// keepAlive: the sessions live as long as the process.

@ProviderFor(CitySessions)
final citySessionsProvider = CitySessionsProvider._();

/// Every city's session, mirrored from the [IdentityStore]: one per city,
/// as many cities as the user wants. The logic (login, account id,
/// persistence, renewal) lives in [SignInService] and [IdentityStore];
/// this notifier exposes it to the UI and never holds a token.
// keepAlive: the sessions live as long as the process.
final class CitySessionsProvider
    extends $NotifierProvider<CitySessions, SignedInCities> {
  /// Every city's session, mirrored from the [IdentityStore]: one per city,
  /// as many cities as the user wants. The logic (login, account id,
  /// persistence, renewal) lives in [SignInService] and [IdentityStore];
  /// this notifier exposes it to the UI and never holds a token.
  // keepAlive: the sessions live as long as the process.
  CitySessionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'citySessionsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$citySessionsHash();

  @$internal
  @override
  CitySessions create() => CitySessions();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SignedInCities value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SignedInCities>(value),
    );
  }
}

String _$citySessionsHash() => r'56f84cdc3c83f3559ca0523c97be6cff72ada2ec';

/// Every city's session, mirrored from the [IdentityStore]: one per city,
/// as many cities as the user wants. The logic (login, account id,
/// persistence, renewal) lives in [SignInService] and [IdentityStore];
/// this notifier exposes it to the UI and never holds a token.
// keepAlive: the sessions live as long as the process.

abstract class _$CitySessions extends $Notifier<SignedInCities> {
  SignedInCities build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<SignedInCities, SignedInCities>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<SignedInCities, SignedInCities>,
              SignedInCities,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The session of the city on screen ([cityChoiceProvider]). Switching city
/// switches the session at once, with no new login; a city without one is
/// [SignedOut]. Sign-in adds the city's session to the others.
// keepAlive: the session lives as long as the process.

@ProviderFor(SessionController)
final sessionControllerProvider = SessionControllerProvider._();

/// The session of the city on screen ([cityChoiceProvider]). Switching city
/// switches the session at once, with no new login; a city without one is
/// [SignedOut]. Sign-in adds the city's session to the others.
// keepAlive: the session lives as long as the process.
final class SessionControllerProvider
    extends $NotifierProvider<SessionController, Session> {
  /// The session of the city on screen ([cityChoiceProvider]). Switching city
  /// switches the session at once, with no new login; a city without one is
  /// [SignedOut]. Sign-in adds the city's session to the others.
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

String _$sessionControllerHash() => r'34322c2d231e9f6c1207bac0f04d0d686d4373f0';

/// The session of the city on screen ([cityChoiceProvider]). Switching city
/// switches the session at once, with no new login; a city without one is
/// [SignedOut]. Sign-in adds the city's session to the others.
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

/// The signed-in account of the city on screen, or null. Account-scoped
/// providers watch this, never the session itself, so that a token renewal
/// does not rebuild them, and signing out, switching account or switching
/// city resets them all with no manual invalidation list to maintain.

@ProviderFor(accountKey)
final accountKeyProvider = AccountKeyProvider._();

/// The signed-in account of the city on screen, or null. Account-scoped
/// providers watch this, never the session itself, so that a token renewal
/// does not rebuild them, and signing out, switching account or switching
/// city resets them all with no manual invalidation list to maintain.

final class AccountKeyProvider
    extends
        $FunctionalProvider<
          ({String accountId, String contract})?,
          ({String accountId, String contract})?,
          ({String accountId, String contract})?
        >
    with $Provider<({String accountId, String contract})?> {
  /// The signed-in account of the city on screen, or null. Account-scoped
  /// providers watch this, never the session itself, so that a token renewal
  /// does not rebuild them, and signing out, switching account or switching
  /// city resets them all with no manual invalidation list to maintain.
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
