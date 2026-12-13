/// The theme the user picked in Préférences.
enum ThemeChoice {
  system,
  light,
  dark;

  /// The stored value ([name]); nothing or an unknown value follows the
  /// system.
  static ThemeChoice parse(String? raw) =>
      values.where((c) => c.name == raw).firstOrNull ?? ThemeChoice.system;
}

/// Whether the app shows its dark theme: the user's choice, or the
/// system's when the choice is [ThemeChoice.system].
bool darkThemeFor(ThemeChoice choice, {required bool systemDark}) => switch (choice) {
  ThemeChoice.system => systemDark,
  ThemeChoice.light => false,
  ThemeChoice.dark => true,
};
