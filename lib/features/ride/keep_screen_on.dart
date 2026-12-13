import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../state/screen_wake.dart';

/// Keeps the screen on while [when] holds, this widget is visible (an
/// inactive tab or a covered route turns its tickers off) and the
/// preference allows it. Used by the map in ride mode and the ride screen.
class KeepScreenOn extends ConsumerStatefulWidget {
  const KeepScreenOn({super.key, required this.when, required this.child});

  final bool when;
  final Widget child;

  @override
  ConsumerState<KeepScreenOn> createState() => _KeepScreenOnState();
}

class _KeepScreenOnState extends ConsumerState<KeepScreenOn> {
  late final ScreenWakeHolds _holds;
  bool _holding = false;

  @override
  void initState() {
    super.initState();
    _holds = ref.read(screenWakeHoldsProvider.notifier);
  }

  @override
  void dispose() {
    if (_holding) scheduleMicrotask(_holds.release);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final want =
        widget.when &&
        TickerMode.valuesOf(context).enabled &&
        ref.watch(rideScreenOnChoiceProvider);
    if (want != _holding) {
      _holding = want;
      // After the build: a provider may not change while widgets build.
      scheduleMicrotask(want ? _holds.hold : _holds.release);
    }
    return widget.child;
  }
}
