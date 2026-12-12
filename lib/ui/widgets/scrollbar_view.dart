import 'package:flutter/material.dart';

/// Scrolls [child] sideways with an always-visible scrollbar.
///
/// Used for wide content (like truth tables with many step columns) inside
/// a page that itself scrolls vertically.
///
/// The widget owns its own [ScrollController]. A [Scrollbar] without one
/// falls back to the PrimaryScrollController, which throws "The Scrollbar's
/// ScrollController has no ScrollPosition attached" on desktop and web.
class HorizontalScrollView extends StatefulWidget {
  const HorizontalScrollView({super.key, required this.child});

  final Widget child;

  @override
  State<HorizontalScrollView> createState() => _HorizontalScrollViewState();
}

class _HorizontalScrollViewState extends State<HorizontalScrollView> {
  final _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scrollbar(
      controller: _controller,
      // Phones hide scrollbars until you scroll; keep it showing so it is
      // obvious the table is wider than the screen.
      thumbVisibility: true,
      child: SingleChildScrollView(
        controller: _controller,
        scrollDirection: Axis.horizontal,
        // Room below the content so the scrollbar doesn't cover it.
        padding: const EdgeInsets.only(bottom: 12),
        child: widget.child,
      ),
    );
  }
}
