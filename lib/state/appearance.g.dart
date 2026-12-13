// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'appearance.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The theme picked in Préférences; follows the system by default.
// keepAlive: a user preference kept across screens.

@ProviderFor(ThemeSetting)
final themeSettingProvider = ThemeSettingProvider._();

/// The theme picked in Préférences; follows the system by default.
// keepAlive: a user preference kept across screens.
final class ThemeSettingProvider
    extends $NotifierProvider<ThemeSetting, ThemeChoice> {
  /// The theme picked in Préférences; follows the system by default.
  // keepAlive: a user preference kept across screens.
  ThemeSettingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'themeSettingProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$themeSettingHash();

  @$internal
  @override
  ThemeSetting create() => ThemeSetting();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ThemeChoice value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ThemeChoice>(value),
    );
  }
}

String _$themeSettingHash() => r'7d12aa2b4ccf64a7ed3a8335f08151943ab4726e';

/// The theme picked in Préférences; follows the system by default.
// keepAlive: a user preference kept across screens.

abstract class _$ThemeSetting extends $Notifier<ThemeChoice> {
  ThemeChoice build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<ThemeChoice, ThemeChoice>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ThemeChoice, ThemeChoice>,
              ThemeChoice,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Whether the app shows its dark theme, given the system's brightness
/// ([systemDark]), which the app root reads from the platform.

@ProviderFor(darkTheme)
final darkThemeProvider = DarkThemeFamily._();

/// Whether the app shows its dark theme, given the system's brightness
/// ([systemDark]), which the app root reads from the platform.

final class DarkThemeProvider extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Whether the app shows its dark theme, given the system's brightness
  /// ([systemDark]), which the app root reads from the platform.
  DarkThemeProvider._({
    required DarkThemeFamily super.from,
    required bool super.argument,
  }) : super(
         retry: null,
         name: r'darkThemeProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$darkThemeHash();

  @override
  String toString() {
    return r'darkThemeProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    final argument = this.argument as bool;
    return darkTheme(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is DarkThemeProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$darkThemeHash() => r'22f9e338344a8ad9834c323ea0dbd8e575f6e281';

/// Whether the app shows its dark theme, given the system's brightness
/// ([systemDark]), which the app root reads from the platform.

final class DarkThemeFamily extends $Family
    with $FunctionalFamilyOverride<bool, bool> {
  DarkThemeFamily._()
    : super(
        retry: null,
        name: r'darkThemeProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Whether the app shows its dark theme, given the system's brightness
  /// ([systemDark]), which the app root reads from the platform.

  DarkThemeProvider call(bool systemDark) =>
      DarkThemeProvider._(argument: systemDark, from: this);

  @override
  String toString() => r'darkThemeProvider';
}
