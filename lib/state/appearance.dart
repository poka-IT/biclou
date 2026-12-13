import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../core/log/log.dart';
import '../core/pref_keys.dart';
import '../domain/appearance.dart';
import 'environment.dart';

export '../domain/appearance.dart' show ThemeChoice;

part 'appearance.g.dart';

/// The theme picked in Préférences; follows the system by default.
// keepAlive: a user preference kept across screens.
@Riverpod(keepAlive: true)
class ThemeSetting extends _$ThemeSetting {
  @override
  ThemeChoice build() =>
      ThemeChoice.parse(ref.watch(preferencesProvider).getString(PrefKeys.theme));

  void set(ThemeChoice choice) {
    state = choice;
    ref.read(preferencesProvider).setString(PrefKeys.theme, choice.name).ignore();
    log.i('app', 'theme', {'choice': choice.name});
  }
}

/// Whether the app shows its dark theme, given the system's brightness
/// ([systemDark]), which the app root reads from the platform.
@riverpod
bool darkTheme(Ref ref, bool systemDark) =>
    darkThemeFor(ref.watch(themeSettingProvider), systemDark: systemDark);
