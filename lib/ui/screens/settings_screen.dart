import 'package:flutter/material.dart';

import '../models/app_settings.dart';
import '../theme/truth_colors.dart';

/// App-wide choices: light/dark mode and how truth values are shown.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = AppSettingsScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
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
        children: [
          SwitchListTile(
            secondary: Icon(isDark ? Icons.dark_mode : Icons.light_mode),
            title: const Text('Dark mode'),
            // Until the user picks, the app follows the phone's setting.
            subtitle: settings.themeMode == ThemeMode.system
                ? const Text("Following your phone's setting")
                : null,
            value: isDark,
            onChanged: (dark) =>
                settings.themeMode = dark ? ThemeMode.dark : ThemeMode.light,
          ),
          ListTile(
            leading: const Icon(Icons.looks_one_outlined),
            title: const Text('Truth values'),
            subtitle: const Text('In the table and symbol buttons'),
            trailing: SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(value: false, label: valuesLabel('T', 'F')),
                ButtonSegment(value: true, label: valuesLabel('1', '0')),
              ],
              selected: {settings.useBinary},
              onSelectionChanged: (s) => settings.useBinary = s.first,
            ),
          ),
        ],
      ),
    );
  }
}
