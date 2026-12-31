import 'package:flutter/material.dart';

/// The small print under anything Claude made: "[made] by Claude, which can
/// make mistakes."
class ClaudeNote extends StatelessWidget {
  const ClaudeNote(this.made, {super.key});

  /// What Claude did, e.g. "Written".
  final String made;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      '$made by Claude, which can make mistakes.',
      style: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}
