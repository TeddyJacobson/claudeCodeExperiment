import 'package:flutter/widgets.dart';

/// Rebuilds [child] from scratch whenever new fonts finish loading.
///
/// On the web, Flutter downloads fallback fonts for symbols like `→` only
/// once they are first drawn. A [Table] with intrinsic column widths
/// measures its columns before that font arrives and does not re-measure
/// afterwards, so headers like `p → q` stay clipped. Giving the child a new
/// key on every font change forces a fresh layout with the real glyph sizes.
class RelayoutOnFontLoad extends StatefulWidget {
  const RelayoutOnFontLoad({super.key, required this.child});

  final Widget child;

  @override
  State<RelayoutOnFontLoad> createState() => _RelayoutOnFontLoadState();
}

class _RelayoutOnFontLoadState extends State<RelayoutOnFontLoad> {
  /// Bumped on every font change; used as the child's key.
  int _fontGeneration = 0;

  void _onFontsChanged() => setState(() => _fontGeneration++);

  @override
  void initState() {
    super.initState();
    PaintingBinding.instance.systemFonts.addListener(_onFontsChanged);
  }

  @override
  void dispose() {
    PaintingBinding.instance.systemFonts.removeListener(_onFontsChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      KeyedSubtree(key: ValueKey(_fontGeneration), child: widget.child);
}
