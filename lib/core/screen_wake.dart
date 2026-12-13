/// Keeps the screen on while the app is in front. The app plugs
/// wakelock_plus behind it (`lib/platform/screen_wake.dart`); tests use a
/// fake that records the calls.
abstract interface class ScreenWake {
  /// Keeps the screen on, or lets it sleep again. Never throws: a platform
  /// refusal leaves the screen to its usual timeout.
  Future<void> keepOn(bool on);
}
