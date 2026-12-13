import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// "Glissez pour libérer": a deliberate gesture for an action that cannot
/// be undone (unlock, purchase). The knob must travel 85 % of the track;
/// releasing earlier springs it back. Screen readers get a plain button
/// action instead of the gesture.
class SwipeToConfirm extends StatefulWidget {
  const SwipeToConfirm({
    super.key,
    required this.label,
    required this.onConfirmed,
    this.icon = LucideIcons.lockOpen,
    this.enabled = true,
    this.busy = false,
  });

  final String label;
  final VoidCallback onConfirmed;
  final IconData icon;
  final bool enabled;

  /// Shows a spinner in the knob and ignores gestures.
  final bool busy;

  @override
  State<SwipeToConfirm> createState() => _SwipeToConfirmState();
}

class _SwipeToConfirmState extends State<SwipeToConfirm> with SingleTickerProviderStateMixin {
  static const _height = 68.0;
  static const _knob = 60.0;
  static const _threshold = 0.85;

  late final AnimationController _back = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  )..addListener(() => setState(() => _dx = _from * (1 - Curves.easeOut.transform(_back.value))));

  double _dx = 0;
  double _from = 0;
  bool _done = false;

  @override
  void didUpdateWidget(SwipeToConfirm old) {
    super.didUpdateWidget(old);
    // Back to the start once the action finished (failure or new attempt).
    if (old.busy && !widget.busy) _reset();
  }

  @override
  void dispose() {
    _back.dispose();
    super.dispose();
  }

  void _reset() {
    _done = false;
    _from = _dx;
    _back.forward(from: 0);
  }

  void _confirm() {
    if (_done) return;
    _done = true;
    HapticFeedback.mediumImpact();
    widget.onConfirmed();
  }

  @override
  Widget build(BuildContext context) {
    final active = widget.enabled && !widget.busy;
    return LayoutBuilder(
      builder: (context, constraints) {
        final travel = constraints.maxWidth - _knob - 8;
        final progress = travel <= 0 ? 0.0 : (_dx / travel).clamp(0.0, 1.0);
        return Semantics(
          button: true,
          enabled: active,
          label: widget.label,
          onTap: active ? _confirm : null,
          excludeSemantics: true,
          child: Container(
            height: _height,
            decoration: BoxDecoration(
              color: Palette.field,
              borderRadius: BorderRadius.circular(Radii.action),
              border: Border.all(color: Palette.outline.withValues(alpha: 0.6)),
            ),
            child: Stack(
              alignment: Alignment.centerLeft,
              children: [
                // The label sits on the track right of the knob, and shrinks
                // when it is longer than the track (the friend's unlock).
                Padding(
                  padding: const EdgeInsets.only(left: 4 + _knob + Space.s, right: Space.m),
                  child: Center(
                    child: Opacity(
                      opacity: (1 - progress * 1.4).clamp(0.0, 1.0) * (active ? 1 : 0.5),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              widget.label,
                              style: TextStyles.button.copyWith(color: Palette.text2),
                            ),
                            const SizedBox(width: Space.m),
                            Icon(LucideIcons.chevronsRight, size: 20, color: Palette.muted),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 4 + _dx,
                  child: GestureDetector(
                    onHorizontalDragUpdate: active
                        ? (d) => setState(() => _dx = (_dx + d.delta.dx).clamp(0.0, travel))
                        : null,
                    onHorizontalDragEnd: active
                        ? (_) {
                            if (progress >= _threshold) {
                              setState(() => _dx = travel);
                              _confirm();
                            } else {
                              _reset();
                            }
                          }
                        : null,
                    child: Container(
                      width: _knob,
                      height: _knob,
                      decoration: BoxDecoration(
                        color: active || widget.busy ? Palette.brick : Palette.relief,
                        shape: BoxShape.circle,
                        boxShadow: active
                            ? [
                                BoxShadow(
                                  color: Palette.brick.withValues(alpha: 0.35),
                                  blurRadius: 18,
                                ),
                              ]
                            : null,
                      ),
                      child: widget.busy
                          ? Padding(
                              padding: const EdgeInsets.all(18),
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Palette.ink,
                              ),
                            )
                          : Icon(widget.icon, color: Palette.ink, size: 24),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
