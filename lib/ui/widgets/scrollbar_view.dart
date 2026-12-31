import 'package:flutter/material.dart';

/// Scrolls [child] along [axis] with a scrollbar that stays visible.
///
/// Phones normally hide scrollbars until you start scrolling; keeping the
/// bar showing makes it obvious there is more content. It only appears
/// when the content is actually larger than the viewport.
///
/// Used for the editor page (vertical), wide tables inside it
/// (horizontal), Settings and, via [ScrollbarView.builder], the saved lists.
///
/// The widget owns its own [ScrollController]. A [Scrollbar] without one
/// falls back to the PrimaryScrollController, which throws "The Scrollbar's
/// ScrollController has no ScrollPosition attached" on desktop and web.
class ScrollbarView extends StatefulWidget {
  const ScrollbarView({
    super.key,
    this.axis = Axis.vertical,
    this.padding,
    required Widget this.child,
  }) : itemCount = 0,
       itemBuilder = null;

  /// A vertical list that only builds the items on screen (like
  /// [ListView.builder]), for lists that can grow long.
  const ScrollbarView.builder({
    super.key,
    this.padding,
    required this.itemCount,
    required IndexedWidgetBuilder this.itemBuilder,
  }) : axis = Axis.vertical,
       child = null;

  final Axis axis;
  final EdgeInsetsGeometry? padding;

  /// The scrolled content (default constructor).
  final Widget? child;

  /// The list items ([ScrollbarView.builder]).
  final int itemCount;
  final IndexedWidgetBuilder? itemBuilder;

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
      child: switch (widget.itemBuilder) {
        final itemBuilder? => ListView.builder(
          controller: _controller,
          padding: widget.padding,
          itemCount: widget.itemCount,
          itemBuilder: itemBuilder,
        ),
        null => SingleChildScrollView(
          controller: _controller,
          scrollDirection: widget.axis,
          padding: widget.padding,
          child: widget.child,
        ),
      },
    );
  }
}
