import 'package:flutter/material.dart';

import '../models/proposition_input.dart';

/// An outlined text field for one proposition, with a trash button beside it.
///
/// The field shows its [label] and any parse error; the button removes
/// (or clears) the proposition.
class PropositionField extends StatelessWidget {
  const PropositionField({
    super.key,
    required this.input,
    required this.label,
    required this.onRemove,
    this.onSubmitted,
    this.removeTooltip,
  });

  final PropositionInput input;

  /// Shown on the field's border, e.g. "Proposition 1" or "Conclusion".
  final String label;

  /// Called when the trash button is pressed.
  final VoidCallback onRemove;

  /// The trash button's tooltip; defaults to "Remove [label]".
  final String? removeTooltip;

  /// Called when the user presses Enter in the field.
  final VoidCallback? onSubmitted;

  @override
  Widget build(BuildContext context) {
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
            textInputAction: onSubmitted == null
                ? TextInputAction.done
                : TextInputAction.next,
            onSubmitted: (_) => onSubmitted?.call(),
            style: const TextStyle(fontSize: 18),
            decoration: InputDecoration(
              labelText: label,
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
            tooltip: removeTooltip ?? 'Remove ${label.toLowerCase()}',
            icon: const Icon(Icons.delete_outline),
            onPressed: onRemove,
          ),
        ),
      ],
    );
  }
}
