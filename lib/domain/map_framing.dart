/// Where the camera puts a pin it flies to, as the vertical offset in
/// logical pixels of the pin's point from the centre of the map view
/// (positive is lower): the `offset` of `MapController.move`.
///
/// The point lands at [aim] of the view's height, the middle by default:
/// a station bubble, drawn above its point, then sits just above the middle
/// of the screen. The pin draws [above] pixels above its point and [below]
/// under it; the map is covered from the top of the view down to
/// [coveredTop] (search bar, filters, banners) and from [coveredBottom] to
/// the bottom (the sheet). The pin is moved the least needed to stay [gap]
/// clear of both. When the strip between them is too short for it, its
/// drawing goes in the middle of the strip; when nothing of the map shows,
/// the point stays at [aim].
double focusOffsetY({
  required double viewHeight,
  required double coveredTop,
  required double coveredBottom,
  required double above,
  double below = 0,
  double aim = 0.5,
  double gap = 8,
}) {
  final preferred = viewHeight * aim;
  final highest = coveredTop + gap + above;
  final lowest = coveredBottom - gap - below;
  final double y;
  if (highest <= lowest) {
    y = preferred.clamp(highest, lowest);
  } else if (coveredBottom > coveredTop) {
    y = (coveredTop + coveredBottom) / 2 + (above - below) / 2;
  } else {
    y = preferred;
  }
  return y - viewHeight / 2;
}
