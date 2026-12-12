import 'package:flutter/material.dart';

/// Scrolls [child] along [axis] with a scrollbar that stays visible.
///
/// Phones normally hide scrollbars until you start scrolling; keeping the
/// bar showing makes it obvious there is more content. It only appears
/// when the content is actually larger than the viewport.
///
/// Used for the whole truth table page (vertical) and for wide tables
/// inside it (horizontal).
///
/// The widget owns its own [ScrollController]. A [Scrollbar] without one
/// falls back to the PrimaryScrollController, which throws "The Scrollbar's
/// ScrollController has no ScrollPosition attached" on desktop and web.
class ScrollbarView extends StatefulWidget {
  const ScrollbarView({
    super.key,
    this.axis = Axis.vertical,
    this.padding,
    required this.child,
  });

  final Axis axis;
  final EdgeInsetsGeometry? padding;
  final Widget child;

  @override
  State<ScrollbarView> createState() => _ScrollbarViewState();
}

class _ScrollbarViewState extends State<ScrollbarView> {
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
      thumbVisibility: true,
      child: SingleChildScrollView(
        controller: _controller,
        scrollDirection: widget.axis,
        padding: widget.padding,
        child: widget.child,
      ),
    );
  }
}
