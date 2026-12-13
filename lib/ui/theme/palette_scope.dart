import 'package:flutter/widgets.dart';

import 'tokens.dart';

/// Puts [scheme] in use for the [Palette] and [TextStyles] tokens, then
/// builds [builder].
///
/// Widgets read the tokens as plain getters, with no dependency on an
/// inherited widget. When [scheme] changes, every element below is marked
/// dirty: the whole subtree rebuilds in the same frame with the new
/// colours and keeps its state (routes, scroll offsets, map camera, text
/// fields).
class PaletteScope extends StatefulWidget {
  const PaletteScope({super.key, required this.scheme, required this.builder});

  final PaletteScheme scheme;

  /// Runs once [scheme] is in use, so it may read the tokens (buildTheme).
  final WidgetBuilder builder;

  @override
  State<PaletteScope> createState() => _PaletteScopeState();
}

class _PaletteScopeState extends State<PaletteScope> {
  @override
  void initState() {
    super.initState();
    Palette.use(widget.scheme);
  }

  @override
  void didUpdateWidget(PaletteScope old) {
    super.didUpdateWidget(old);
    if (identical(old.scheme, widget.scheme)) return;
    Palette.use(widget.scheme);
    // Called while the parent builds: marking descendants dirty is allowed
    // then, and they rebuild in this same build pass.
    void dirty(Element e) {
      e.markNeedsBuild();
      e.visitChildren(dirty);
    }

    (context as Element).visitChildren(dirty);
  }

  @override
  Widget build(BuildContext context) => widget.builder(context);
}
