import 'package:flutter/material.dart';

import '../models/proposition_input.dart';

/// An outlined text field for one proposition, with a trash button beside it.
///
/// The field shows a numbered label and any parse error; the button
/// removes the proposition.
class PropositionField extends StatelessWidget {
  const PropositionField({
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
    // Just the outlined field and a trash button beside it; no extra
    // container border around the pair.
    return Row(
      // Top-aligned so the button stays beside the field, not centred
      // against the field plus its error text.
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
        Padding(
          // Nudges the 48px button down to the middle of the ~58px field.
          padding: const EdgeInsets.only(left: 4, top: 5),
          child: IconButton(
            tooltip: 'Remove proposition $number',
            icon: const Icon(Icons.delete_outline),
            onPressed: onRemove,
          ),
        ),
      ],
    );
  }
}
