import 'package:flutter/material.dart';

/// Multi-line text field for propositions plus a row of symbol buttons.
///
/// Each line of the field is treated as a separate proposition. The buttons
/// insert logic symbols at the cursor, which matters on phones where `∧`,
/// `→` etc. are hard to type.
class PropositionEditor extends StatelessWidget {
  const PropositionEditor({
    super.key,
    required this.controller,
    this.errorText,
  });

  final TextEditingController controller;

  /// Parse error to display under the field, if any.
  final String? errorText;

  /// Symbols offered as quick-insert buttons, with a tooltip each.
  static const List<(String, String)> _symbols = [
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: controller,
          minLines: 1,
          maxLines: 4,
          autocorrect: false,
          enableSuggestions: false,
          style: const TextStyle(fontSize: 18),
          decoration: InputDecoration(
            labelText: 'Propositions (one per line)',
            hintText: 'e.g.  (p -> q) & ~q -> ~p',
            border: const OutlineInputBorder(),
            errorText: errorText,
            errorMaxLines: 3,
            suffixIcon: IconButton(
              tooltip: 'Clear',
              icon: const Icon(Icons.clear),
              onPressed: controller.clear,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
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
                  onPressed: () => _insert(symbol),
                  child: Text(symbol, style: const TextStyle(fontSize: 18)),
                ),
              ),
          ],
        ),
      ],
    );
  }

  /// Replaces the current selection (or inserts at the cursor) with [text].
  void _insert(String text) {
    final value = controller.value;
    final selection = value.selection;
    // If the field has never been focused there is no valid selection;
    // append to the end in that case.
    final start = selection.isValid ? selection.start : value.text.length;
    final end = selection.isValid ? selection.end : value.text.length;
    controller.value = value.copyWith(
      text: value.text.replaceRange(start, end, text),
      selection: TextSelection.collapsed(offset: start + text.length),
      composing: TextRange.empty,
    );
  }
}
