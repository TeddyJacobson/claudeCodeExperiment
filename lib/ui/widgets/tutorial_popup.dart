import 'dart:math';

import 'package:flutter/material.dart';

import '../../logic/parser.dart';
import '../../logic/proof_search.dart';
import '../../logic/truth_table.dart';

/// What the first-open tutorial says: a welcome, then something about each
/// [tab] (from 0). [limits] is shown fainter, below [text].
final List<({int? tab, String title, String text, String limits})> _steps = [
  (
    tab: null,
    title: 'Welcome!',
    text:
        'Propositional Logic Solver builds truth tables and proves arguments '
        'step by step.',
    limits: "Here's a quick look at the three tabs.",
  ),
  (
    tab: 0,
    title: 'Truth Table Generator',
    text: 'Enter one or more propositions to see their truth table.',
    limits:
        'Each proposition can have up to $maxPropositionLength characters, '
        'and each table up to ${TruthTable.maxVariables} variables.',
  ),
  (
    tab: 1,
    title: 'Direct Proof Solver',
    text:
        'Enter premises and a conclusion to check whether the argument is '
        'valid. If it is, the solver looks for a step-by-step proof. If not, '
        'you get a counterexample.',
    limits:
        'The search stops after ${maxSearchTime.inMinutes} minute, or sooner '
        'if it reaches the Proof Search Limit in Settings, so some valid '
        'arguments get no proof. The truth table size limits apply here too.',
  ),
  (
    tab: 2,
    title: 'Settings',
    text:
        'Change the theme, how truth values are shown, and how far the solver '
        'searches for a proof. You can also delete all your saved truth '
        'tables or arguments.',
    limits:
        'Gen AI features are off to begin with. You can turn them on here '
        'with your own Claude API key.',
  ),
];

/// Dims the page above the bottom navigation bar and shows step number [step]
/// (from 0) of the tutorial: a popup pointing down at the tab it is about, or
/// in the middle of the page for the welcome.
class TutorialPopup extends StatelessWidget {
  const TutorialPopup({
    super.key,
    required this.step,
    required this.onNext,
    required this.onSkip,
  });

  static final int stepCount = _steps.length;

  /// The tab to show behind step number [step].
  static int tabFor(int step) => _steps[step].tab ?? 0;

  final int step;

  /// Called by the Next button, or Done on the last step.
  final VoidCallback onNext;
  final VoidCallback onSkip;

  static const _margin = 16.0;
  static const _maxWidth = 400.0;
  static const _arrowSize = Size(24, 12);
  static const _tabCount = 3;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.surfaceContainerHigh;
    final tab = _steps[step].tab;
    return Stack(
      children: [
        // Also keeps taps and screen readers off the page behind.
        const ModalBarrier(dismissible: false, color: Colors.black54),
        SafeArea(
          bottom: false, // the navigation bar is there
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final popupWidth = min(width - 2 * _margin, _maxWidth);
              // The tabs share the width equally.
              final target = tab == null
                  ? width / 2
                  : width * (tab + 0.5) / _tabCount;
              final left = (target - popupWidth / 2).clamp(
                _margin,
                width - _margin - popupWidth,
              );
              return Padding(
                padding: EdgeInsets.only(left: left, top: _margin, bottom: 4),
                child: SizedBox(
                  width: popupWidth,
                  child: Column(
                    mainAxisAlignment: tab == null
                        ? MainAxisAlignment.center
                        : MainAxisAlignment.end,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Flexible(
                        child: Material(
                          color: color,
                          borderRadius: BorderRadius.circular(24),
                          child: _content(context),
                        ),
                      ),
                      if (tab != null)
                        Padding(
                          padding: EdgeInsets.only(
                            left: target - left - _arrowSize.width / 2,
                          ),
                          child: CustomPaint(
                            key: const Key('tutorial arrow'),
                            size: _arrowSize,
                            painter: _ArrowPainter(color),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _content(BuildContext context) {
    final theme = Theme.of(context);
    final (tab: _, :title, :text, :limits) = _steps[step];
    final last = step == stepCount - 1;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Scrolls if a large font size leaves too little room.
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.titleLarge),
                  const SizedBox(height: 12),
                  Text(text),
                  const SizedBox(height: 12),
                  Text(
                    limits,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            // These wrap if a large font size makes them too wide.
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  '${step + 1} of $stepCount',
                  style: theme.textTheme.bodySmall,
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    if (!last)
                      TextButton(onPressed: onSkip, child: const Text('Skip')),
                    FilledButton(
                      onPressed: onNext,
                      child: Text(last ? 'Done' : 'Next'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A triangle pointing down.
class _ArrowPainter extends CustomPainter {
  const _ArrowPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
    Path()
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close(),
    Paint()..color = color,
  );

  @override
  bool shouldRepaint(_ArrowPainter old) => old.color != color;
}
