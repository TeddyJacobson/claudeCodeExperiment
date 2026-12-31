import 'package:flutter/material.dart';

/// The big button that starts a screen's work. While [busy] it can't be
/// tapped and shows a spinner; [label] can then say what is going on.
class RunButton extends StatelessWidget {
  const RunButton({
    super.key,
    required this.label,
    required this.busy,
    required this.onPressed,
  });

  final String label;
  final bool busy;

  /// Null greys the button out.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => FilledButton.icon(
    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
    onPressed: busy ? null : onPressed,
    icon: busy ? const BusyIcon() : const Icon(Icons.play_arrow),
    label: Text(label),
  );
}

/// A button icon showing that something is being worked on.
class BusyIcon extends StatelessWidget {
  const BusyIcon({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox.square(
    dimension: 18,
    child: CircularProgressIndicator(strokeWidth: 2),
  );
}
