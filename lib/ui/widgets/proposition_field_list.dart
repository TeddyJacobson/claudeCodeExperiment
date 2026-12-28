import 'package:flutter/material.dart';

import '../models/proposition_list.dart';
import 'proposition_field.dart';

/// Every field of a [PropositionList], one under another, labelled
/// "[label] 1", "[label] 2"... Enter in a field adds a new one below it.
class PropositionFieldList extends StatelessWidget {
  const PropositionFieldList({
    super.key,
    required this.list,
    required this.label,
  });

  final PropositionList list;

  /// What each field is, e.g. "Proposition" or "Premise".
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      spacing: 8,
      children: [
        for (final (i, input) in list.inputs.indexed)
          PropositionField(
            // Keyed by the input so state follows the right field on removal.
            key: ObjectKey(input),
            input: input,
            label: '$label ${i + 1}',
            onRemove: () => list.remove(input),
            onSubmitted: () => list.add(index: i + 1),
          ),
      ],
    );
  }
}
