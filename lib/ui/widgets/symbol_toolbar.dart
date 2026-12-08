import 'package:flutter/material.dart';

import '../theme/truth_colors.dart';

/// A row of buttons that insert logic symbols into the active text field.
///
/// Only symbols that are hard to type on a normal keyboard belong here
/// (`∧`, `→`, ...); easy ones such as parentheses are left out on purpose.
class SymbolToolbar extends StatelessWidget {
  const SymbolToolbar({super.key, required this.onInsert});

  /// Called with the symbol text when a button is pressed.
  final ValueChanged<String> onInsert;

  /// Symbols offered as quick-insert buttons, with a tooltip each.
  ///
  /// T and F are coloured like truth values (see [TruthColors]) to show
  /// they are constants rather than variables.
  static const List<(String, String)> _symbols = [
    ('¬', 'Not'),
    ('∧', 'And'),
    ('∨', 'Or'),
    ('⊕', 'Exclusive or'),
    ('↑', 'Sheffer stroke (NAND)'),
    ('→', 'Implies'),
    ('↔', 'If and only if'),
    ('T', 'True'),
    ('F', 'False'),
  ];

  @override
  Widget build(BuildContext context) {
    final truthColors = TruthColors.of(context);
    const symbolStyle = TextStyle(fontSize: 18);
    // TextFieldTapRegion makes taps on these buttons count as "inside" the
    // text fields, so the focused field keeps focus (and its cursor) instead
    // of being unfocused by a tap outside it on web/desktop.
    return TextFieldTapRegion(
      child: Wrap(
        spacing: 4,
        runSpacing: 4,
        children: [
          for (final (symbol, tooltip) in _symbols)
            Tooltip(
              message: tooltip,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(44, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                onPressed: () => onInsert(symbol),
                // highlightConstants colours T/F and leaves operators alone.
                child: Text.rich(
                  truthColors.highlightConstants(symbol, style: symbolStyle),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
