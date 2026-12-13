import 'dart:math' as math;

import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// One side of a [SwipeActions].
final class SwipeAction {
  const SwipeAction({
    required this.label,
    required this.icon,
    required this.color,
    required this.tint,
    required this.ink,
    required this.onTriggered,
  });

  final String label;
  final IconData icon;

  /// The background past the threshold, and the icon and label before it.
  final Color color;

  /// The background before the threshold.
  final Color tint;

  /// The icon and label on [color].
  final Color ink;
  final VoidCallback onTriggered;
}

/// A row of a list that answers a horizontal drag with one action per side,
/// then springs back: it never leaves its list.
///
/// The row follows the finger. The side it uncovers shows the action's
/// colour, icon and label, and a ring around the icon fills up to the
/// threshold. Past it the background turns solid, the icon grows and the
/// phone ticks; releasing there runs the action. Releasing before, or
/// coming back under the threshold, does nothing. Speed never counts: a
/// quick flick short of the threshold does nothing either.
///
/// Only horizontal drags are claimed, so the vertical scroll of the list or
/// sheet around it keeps working. A side without an action does not move.
/// Screen readers get the actions as custom actions.
class SwipeActions extends StatefulWidget {
  const SwipeActions({
    super.key,
    required this.child,
    this.right,
    this.left,
    this.radius = Radii.card,
  });

  final Widget child;

  /// Run by dragging the row to the right; shown on its left.
  final SwipeAction? right;

  /// Run by dragging the row to the left; shown on its right.
  final SwipeAction? left;

  /// Corner radius of [child], given to the uncovered background.
  final double radius;

  /// Share of the row's width to drag past, within [minThreshold] and
  /// [maxThreshold].
  static const threshold = 0.4;
  static const minThreshold = 96.0;
  static const maxThreshold = 160.0;

  @override
  State<SwipeActions> createState() => _SwipeActionsState();
}

class _SwipeActionsState extends State<SwipeActions> with SingleTickerProviderStateMixin {
  /// Past the threshold the row follows the finger at this rate, up to
  /// [_maxTravel] times the threshold.
  static const _friction = 0.4;
  static const _maxTravel = 1.5;

  late final AnimationController _back =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 240))
        ..addListener(() {
          setState(() => _dx = _from * (1 - Curves.easeOutCubic.transform(_back.value)));
        })
        ..addStatusListener((status) {
          if (status == AnimationStatus.completed) setState(() => _armed = false);
        });

  double _dx = 0;
  double _from = 0;
  double _limit = SwipeActions.maxThreshold;
  bool _armed = false;
  bool _dragging = false;

  @override
  void dispose() {
    _back.dispose();
    super.dispose();
  }

  void _start(DragStartDetails _) {
    _back.stop();
    _dragging = true;
    _armed = _dx.abs() >= _limit;
  }

  void _update(DragUpdateDetails d) {
    final delta = (d.primaryDelta ?? d.delta.dx) * (_dx.abs() >= _limit ? _friction : 1);
    var dx = _dx + delta;
    if (widget.right == null && dx > 0) dx = 0;
    if (widget.left == null && dx < 0) dx = 0;
    dx = dx.clamp(-_limit * _maxTravel, _limit * _maxTravel);
    final armed = dx.abs() >= _limit;
    if (armed != _armed) {
      if (armed) {
        HapticFeedback.mediumImpact();
      } else {
        HapticFeedback.selectionClick();
      }
    }
    setState(() {
      _dx = dx;
      _armed = armed;
    });
  }

  void _end(DragEndDetails _) {
    final action = !_armed
        ? null
        : _dx > 0
        ? widget.right
        : widget.left;
    _springBack(keepArmed: action != null);
    action?.onTriggered();
  }

  /// Back to rest. [keepArmed] keeps the solid background on the way back,
  /// so that the row says which action ran.
  void _springBack({bool keepArmed = false}) {
    _dragging = false;
    if (!keepArmed) _armed = false;
    _from = _dx;
    if (_dx == 0) {
      setState(() => _armed = false);
      return;
    }
    _back.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final right = widget.right;
    final left = widget.left;
    if (right == null && left == null) return widget.child;
    return Semantics(
      customSemanticsActions: {
        if (right != null) CustomSemanticsAction(label: right.label): right.onTriggered,
        if (left != null) CustomSemanticsAction(label: left.label): left.onTriggered,
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          _limit = math.min(
            math.max(constraints.maxWidth * SwipeActions.threshold, SwipeActions.minThreshold),
            SwipeActions.maxThreshold,
          );
          final action = _dx > 0
              ? right
              : _dx < 0
              ? left
              : null;
          return GestureDetector(
            onHorizontalDragStart: _start,
            onHorizontalDragUpdate: _update,
            onHorizontalDragEnd: _end,
            onHorizontalDragCancel: () {
              if (_dragging) _springBack();
            },
            child: ClipRRect(
              borderRadius: BorderRadius.circular(widget.radius),
              child: Stack(
                children: [
                  if (action != null)
                    Positioned.fill(
                      child: _Uncovered(
                        action: action,
                        onLeft: _dx > 0,
                        progress: (_dx.abs() / _limit).clamp(0.0, 1.0),
                        armed: _armed,
                        radius: widget.radius,
                      ),
                    ),
                  Transform.translate(offset: Offset(_dx, 0), child: widget.child),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// What the row uncovers: the action's colour, its icon in a ring that
/// fills to the threshold, and its label.
class _Uncovered extends StatelessWidget {
  const _Uncovered({
    required this.action,
    required this.onLeft,
    required this.progress,
    required this.armed,
    required this.radius,
  });

  final SwipeAction action;

  /// Shown on the left side (the row moves right).
  final bool onLeft;

  /// 0 at rest, 1 at the threshold.
  final double progress;
  final bool armed;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final fg = armed ? action.ink : action.color;
    final ring = SizedBox.square(
      dimension: 40,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox.square(
            dimension: 40,
            child: CircularProgressIndicator(
              value: armed ? 1 : progress,
              strokeWidth: 3,
              color: fg,
              backgroundColor: fg.withValues(alpha: 0.25),
            ),
          ),
          AnimatedScale(
            scale: armed ? 1.15 : 1,
            duration: const Duration(milliseconds: 120),
            child: Icon(action.icon, size: 20, color: fg),
          ),
        ],
      ),
    );
    final label = Text(
      action.label,
      style: TextStyles.button.copyWith(color: fg),
      maxLines: 1,
      overflow: TextOverflow.clip,
      softWrap: false,
    );
    return ExcludeSemantics(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        padding: const EdgeInsets.symmetric(horizontal: Space.xl),
        decoration: BoxDecoration(
          color: armed
              ? action.color
              : Color.lerp(action.tint, action.color.withValues(alpha: 0.4), progress),
          borderRadius: BorderRadius.circular(radius),
        ),
        child: Row(
          mainAxisAlignment: onLeft ? MainAxisAlignment.start : MainAxisAlignment.end,
          children: onLeft
              ? [ring, const SizedBox(width: Space.m), Flexible(child: label)]
              : [Flexible(child: label), const SizedBox(width: Space.m), ring],
        ),
      ),
    );
  }
}
