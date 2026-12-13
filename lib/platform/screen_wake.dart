import 'package:wakelock_plus/wakelock_plus.dart';

import '../core/log/log.dart';
import '../core/screen_wake.dart';

/// [ScreenWake] backed by wakelock_plus: a window flag on Android
/// (`FLAG_KEEP_SCREEN_ON`, no permission), the idle timer on iOS. It only
/// acts while the app is in front.
final class WakelockScreenWake implements ScreenWake {
  const WakelockScreenWake();

  @override
  Future<void> keepOn(bool on) async {
    try {
      await WakelockPlus.toggle(enable: on);
      log.i('screen', on ? 'kept on' : 'may sleep');
    } catch (e) {
      log.w('screen', 'wake lock not applied', error: e, data: {'on': on});
    }
  }
}
