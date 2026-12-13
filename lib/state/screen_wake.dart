import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../core/log/log.dart';
import '../core/pref_keys.dart';
import 'environment.dart';

part 'screen_wake.g.dart';

/// Whether the screen stays on during a ride (Préférences). On by default:
/// the map is the rider's guide to a free dock.
// keepAlive: a user preference kept across screens.
@Riverpod(keepAlive: true)
class RideScreenOnChoice extends _$RideScreenOnChoice {
  @override
  bool build() => ref.watch(preferencesProvider).getString(PrefKeys.rideScreenOn) != 'false';

  void set(bool on) {
    state = on;
    ref.read(preferencesProvider).setString(PrefKeys.rideScreenOn, '$on').ignore();
    log.i('screen', 'ride screen on', {'on': on});
  }
}

/// How many visible screens want the screen on (the map in ride mode, the
/// ride screen). The wake lock is taken by the first and let go by the
/// last, so that two screens never undo each other.
// keepAlive: mirrors a process-wide platform state.
@Riverpod(keepAlive: true)
class ScreenWakeHolds extends _$ScreenWakeHolds {
  @override
  int build() => 0;

  void hold() {
    if (!ref.mounted) return;
    state++;
    if (state == 1) ref.read(screenWakeProvider).keepOn(true).ignore();
  }

  void release() {
    if (!ref.mounted || state == 0) return;
    state--;
    if (state == 0) ref.read(screenWakeProvider).keepOn(false).ignore();
  }
}
