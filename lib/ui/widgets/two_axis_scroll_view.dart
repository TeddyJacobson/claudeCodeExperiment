import 'package:flutter/material.dart';

/// Scrolls [child] both vertically and horizontally, with a visible
/// scrollbar for each axis.
///
/// Each axis gets its own [ScrollController] owned by this widget. A
/// [Scrollbar] without an explicit controller falls back to the
/// PrimaryScrollController, which nothing is attached to on desktop and web,
/// and that throws "The Scrollbar's ScrollController has no ScrollPosition
/// attached" as soon as the user scrolls.
///
/// Reusable for any large grid (truth tables now, likely matrices or
/// relation tables later).
class TwoAxisScrollView extends StatefulWidget {
  const TwoAxisScrollView({super.key, required this.child});

  final Widget child;

  @override
  State<TwoAxisScrollView> createState() => _TwoAxisScrollViewState();
}

class _TwoAxisScrollViewState extends State<TwoAxisScrollView> {
  final _vertical = ScrollController();
  final _horizontal = ScrollController();

  @override
  void dispose() {
    _vertical.dispose();
    _horizontal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Vertical scroll on the outside, horizontal on the inside. Each
    // Scrollbar only listens to notifications from its own scroll view
    // (depth 0 relative to the Scrollbar), so they don't react to each other.
    return Scrollbar(
      controller: _vertical,
      child: SingleChildScrollView(
        controller: _vertical,
        child: Scrollbar(
          controller: _horizontal,
          child: SingleChildScrollView(
            controller: _horizontal,
            scrollDirection: Axis.horizontal,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
