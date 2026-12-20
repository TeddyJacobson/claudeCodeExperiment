import 'package:flutter/material.dart';

import '../models/app_settings.dart';
import '../theme/truth_colors.dart';

/// App-wide choices: theme (light, dark, or the phone's default) and how
/// truth values are shown (T/F or 1/0).
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = AppSettingsScope.of(context);
    final truthColors = TruthColors.of(context);

    // Label like "T / F" with the constants in their truth colours.
    Widget valuesLabel(String t, String f) => Text.rich(
      TextSpan(
        children: [
          truthColors.highlightConstants(t),
          const TextSpan(text: ' / '),
          truthColors.highlightConstants(f),
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          _ChoiceSetting<ThemeMode>(
            icon: Icons.brightness_6_outlined,
            title: 'Theme',
            options: const [
              (ThemeMode.light, Text('Light')),
              (ThemeMode.dark, Text('Dark')),
              // Default follows the phone's own light/dark setting.
              (ThemeMode.system, Text('Default')),
            ],
            selected: settings.themeMode,
            onChanged: (mode) => settings.themeMode = mode,
          ),
          _ChoiceSetting<bool>(
            icon: Icons.looks_one_outlined,
            title: 'Truth values',
            options: [
              (false, valuesLabel('T', 'F')),
              (true, valuesLabel('1', '0')),
            ],
            selected: settings.useBinary,
            onChanged: (binary) => settings.useBinary = binary,
          ),
        ],
      ),
    );
  }
}

/// One setting: an icon and title, with a full-width choice of [options]
/// underneath.
///
/// The buttons sit below the title rather than beside it so they never run
/// out of room on a narrow phone or with a large system font size.
class _ChoiceSetting<T> extends StatelessWidget {
  const _ChoiceSetting({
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
  final ValueChanged<T> onChanged;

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
              Text(title, style: Theme.of(context).textTheme.titleMedium),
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
            onSelectionChanged: (s) => onChanged(s.first),
          ),
        ],
      ),
    );
  }
}
