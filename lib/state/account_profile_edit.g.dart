// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'account_profile_edit.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Saves profile changes. The state is true while a save is under way.

@ProviderFor(ProfileSaver)
final profileSaverProvider = ProfileSaverProvider._();

/// Saves profile changes. The state is true while a save is under way.
final class ProfileSaverProvider extends $NotifierProvider<ProfileSaver, bool> {
  /// Saves profile changes. The state is true while a save is under way.
  ProfileSaverProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'profileSaverProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$profileSaverHash();

  @$internal
  @override
  ProfileSaver create() => ProfileSaver();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$profileSaverHash() => r'af73c33cd36bcc5d86d3192b8fcd611501bc2174';

/// Saves profile changes. The state is true while a save is under way.

abstract class _$ProfileSaver extends $Notifier<bool> {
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
