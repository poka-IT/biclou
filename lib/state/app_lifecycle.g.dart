// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_lifecycle.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Whether the app is in front. Set by the lifecycle listener of the app
/// (lib/app/app.dart); in front until told otherwise, as in tests.
/// Background polling slows down on it (`ongoingPollPeriod`).
// keepAlive: mirrors a process-wide platform state.

@ProviderFor(AppForeground)
final appForegroundProvider = AppForegroundProvider._();

/// Whether the app is in front. Set by the lifecycle listener of the app
/// (lib/app/app.dart); in front until told otherwise, as in tests.
/// Background polling slows down on it (`ongoingPollPeriod`).
// keepAlive: mirrors a process-wide platform state.
final class AppForegroundProvider
    extends $NotifierProvider<AppForeground, bool> {
  /// Whether the app is in front. Set by the lifecycle listener of the app
  /// (lib/app/app.dart); in front until told otherwise, as in tests.
  /// Background polling slows down on it (`ongoingPollPeriod`).
  // keepAlive: mirrors a process-wide platform state.
  AppForegroundProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appForegroundProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appForegroundHash();

  @$internal
  @override
  AppForeground create() => AppForeground();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$appForegroundHash() => r'2a462eb8784c2bc4959cb0399026404aba770fad';

/// Whether the app is in front. Set by the lifecycle listener of the app
/// (lib/app/app.dart); in front until told otherwise, as in tests.
/// Background polling slows down on it (`ongoingPollPeriod`).
// keepAlive: mirrors a process-wide platform state.

abstract class _$AppForeground extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
