import 'package:flutter/material.dart';

/// A button icon showing that Claude is being asked.
class AskingClaudeIcon extends StatelessWidget {
  const AskingClaudeIcon({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox.square(
    dimension: 18,
    child: CircularProgressIndicator(strokeWidth: 2),
  );
}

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
