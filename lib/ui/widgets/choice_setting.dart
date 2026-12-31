import 'package:flutter/material.dart';

/// One setting: an icon and title, with a full-width choice of [options]
/// underneath.
///
/// The buttons sit below the title rather than beside it so they never run
/// out of room on a narrow phone or with a large system font size.
class ChoiceSetting<T> extends StatelessWidget {
  const ChoiceSetting({
    super.key,
    required this.icon,
    required this.title,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  final IconData icon;
  final String title;

  /// (value, label) for each button, in display order.
  final List<(T, Widget)> options;
  final T selected;

  /// Null greys the choice out.
  final ValueChanged<T>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon),
              const SizedBox(width: 16),
              // Wraps if a large font size makes it too wide.
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SegmentedButton<T>(
            showSelectedIcon: false,
            segments: [
              for (final (value, label) in options)
                ButtonSegment(value: value, label: label),
            ],
            selected: {selected},
            onSelectionChanged: switch (onChanged) {
              final onChanged? => (s) => onChanged(s.first),
              null => null,
            },
          ),
        ],
      ),
    );
  }
}
