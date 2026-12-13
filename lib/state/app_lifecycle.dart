import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app_lifecycle.g.dart';

/// Whether the app is in front. Set by the lifecycle listener of the app
/// (lib/app/app.dart); in front until told otherwise, as in tests.
/// Background polling slows down on it (`ongoingPollPeriod`).
// keepAlive: mirrors a process-wide platform state.
@Riverpod(keepAlive: true)
class AppForeground extends _$AppForeground {
  @override
  bool build() => true;

  void set(bool foreground) {
    if (state != foreground) state = foreground;
  }
}
