import 'dart:async';

import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../theme/tokens.dart';

/// Time left until [until], as `mm:ss`, ticking every second. Calls
/// [onElapsed] once when it reaches zero.
class CountdownText extends StatefulWidget {
  const CountdownText({super.key, required this.until, this.style, this.onElapsed});

  final DateTime until;
  final TextStyle? style;
  final VoidCallback? onElapsed;

  @override
  State<CountdownText> createState() => _CountdownTextState();
}

class _CountdownTextState extends State<CountdownText> {
  Timer? _timer;
  bool _fired = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  @override
  void didUpdateWidget(CountdownText old) {
    super.didUpdateWidget(old);
    if (old.until != widget.until) _fired = false;
  }

  void _tick() {
    if (!mounted) return;
    setState(() {});
    if (!_fired && !widget.until.isAfter(clock.now())) {
      _fired = true;
      widget.onElapsed?.call();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final left = widget.until.difference(clock.now());
    return Text(
      Fmt.countdown(left.isNegative ? Duration.zero : left),
      style: widget.style ?? TextStyles.figureSmall.copyWith(color: Palette.brickLight),
    );
  }
}

/// Time elapsed since [since], `m:ss` then `h:mm:ss`, ticking every second
/// (the ride in progress).
class ElapsedText extends StatefulWidget {
  const ElapsedText({super.key, required this.since, this.style});

  final DateTime since;
  final TextStyle? style;

  @override
  State<ElapsedText> createState() => _ElapsedTextState();
}

class _ElapsedTextState extends State<ElapsedText> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = clock.now().difference(widget.since);
    return Text(
      Fmt.countdown(d.isNegative ? Duration.zero : d),
      style: widget.style ?? TextStyles.figure,
    );
  }
}
