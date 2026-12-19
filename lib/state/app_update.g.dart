// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_update.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Coordinates startup checks, manual checks, APK downloads, checksum and
/// signature verification, and launching Android's package installer.
///
/// Inactive on iOS, Google Play and F-Droid installations.
// keepAlive: holds update check and download progress across screens.

@ProviderFor(AppUpdateController)
final appUpdateControllerProvider = AppUpdateControllerProvider._();

/// Coordinates startup checks, manual checks, APK downloads, checksum and
/// signature verification, and launching Android's package installer.
///
/// Inactive on iOS, Google Play and F-Droid installations.
// keepAlive: holds update check and download progress across screens.
final class AppUpdateControllerProvider
    extends $NotifierProvider<AppUpdateController, AppUpdateState> {
  /// Coordinates startup checks, manual checks, APK downloads, checksum and
  /// signature verification, and launching Android's package installer.
  ///
  /// Inactive on iOS, Google Play and F-Droid installations.
  // keepAlive: holds update check and download progress across screens.
  AppUpdateControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appUpdateControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appUpdateControllerHash();

  @$internal
  @override
  AppUpdateController create() => AppUpdateController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AppUpdateState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AppUpdateState>(value),
    );
  }
}

String _$appUpdateControllerHash() =>
    r'457917949ec96e984a785bdc103aeb7191813dc0';

/// Coordinates startup checks, manual checks, APK downloads, checksum and
/// signature verification, and launching Android's package installer.
///
/// Inactive on iOS, Google Play and F-Droid installations.
// keepAlive: holds update check and download progress across screens.

abstract class _$AppUpdateController extends $Notifier<AppUpdateState> {
  AppUpdateState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AppUpdateState, AppUpdateState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AppUpdateState, AppUpdateState>,
              AppUpdateState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
