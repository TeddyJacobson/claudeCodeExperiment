import 'package:flutter/material.dart';

import '../models/proposition_input.dart';

/// A self-contained section for editing a single proposition.
///
/// Shows a numbered label, the text field, any parse error, and a button to
/// remove the proposition.
class PropositionCard extends StatelessWidget {
  const PropositionCard({
    super.key,
    required this.input,
    required this.number,
    required this.onRemove,
    required this.onSubmitted,
  });

  final PropositionInput input;

  /// 1-based position shown in the label ("Proposition 1").
  final int number;

  /// Called when the remove button is pressed.
  final VoidCallback onRemove;

  /// Called when the user presses Enter in the field.
  final VoidCallback onSubmitted;

  @override
  Widget build(BuildContext context) {
    return Card.outlined(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextField(
                controller: input.controller,
                focusNode: input.focusNode,
                autocorrect: false,
                enableSuggestions: false,
                textInputAction: TextInputAction.next,
                onSubmitted: (_) => onSubmitted(),
                style: const TextStyle(fontSize: 18),
                decoration: InputDecoration(
                  labelText: 'Proposition $number',
                  hintText: 'e.g.  (p -> q) & ~q -> ~p',
                  border: const OutlineInputBorder(),
                  errorText: input.error,
                  errorMaxLines: 3,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Remove proposition $number',
              icon: const Icon(Icons.delete_outline),
              onPressed: onRemove,
            ),
          ],
        ),
      ),
    );
  }
}
