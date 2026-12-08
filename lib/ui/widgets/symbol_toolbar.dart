import 'package:flutter/material.dart';

/// A row of buttons that insert logic symbols into the active text field.
///
/// Typing `∧`, `→` etc. is awkward, especially on phones, so these buttons
/// do it for you.
class SymbolToolbar extends StatelessWidget {
  const SymbolToolbar({super.key, required this.onInsert});

  /// Called with the symbol text when a button is pressed.
  final ValueChanged<String> onInsert;

  /// Symbols offered as quick-insert buttons, with a tooltip each.
  static const List<(String, String)> symbols = [
    ('¬', 'Not'),
    ('∧', 'And'),
    ('∨', 'Or'),
    ('⊕', 'Exclusive or'),
    ('→', 'Implies'),
    ('↔', 'If and only if'),
    ('(', 'Open parenthesis'),
    (')', 'Close parenthesis'),
    ('T', 'True'),
    ('F', 'False'),
  ];

  @override
  Widget build(BuildContext context) {
    // TextFieldTapRegion makes taps on these buttons count as "inside" the
    // text fields, so the focused field keeps focus (and its cursor) instead
    // of being unfocused by a tap outside it on web/desktop.
    return TextFieldTapRegion(
      child: Wrap(
        spacing: 4,
        runSpacing: 4,
        children: [
          for (final (symbol, tooltip) in symbols)
            Tooltip(
              message: tooltip,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(44, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                onPressed: () => onInsert(symbol),
                child: Text(symbol, style: const TextStyle(fontSize: 18)),
              ),
            ),
        ],
      ),
    );
  }
}
