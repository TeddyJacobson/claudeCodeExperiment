import 'package:flutter/material.dart';

import '../models/app_settings.dart';
import '../models/argument_library.dart';
import '../models/table_library.dart';
import '../theme/truth_colors.dart';
import '../widgets/ai_settings.dart';
import '../widgets/choice_setting.dart';
import '../widgets/delete_all_tile.dart';
import '../widgets/scrollbar_view.dart';
import '../widgets/search_limit_tile.dart';

/// App-wide choices: theme (light, dark, or the phone's default) and how
/// truth values are shown (T/F or 1/0), the search limit, the opt-in Gen AI
/// features, and deleting all saved items.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = AppSettings.of(context);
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
      // The scrollbar shows only when the settings don't all fit.
      body: ScrollbarView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ChoiceSetting<ThemeMode>(
              icon: Icons.brightness_6_outlined,
              title: 'Theme',
              options: const [
                (ThemeMode.light, Text('Light')),
                (ThemeMode.dark, Text('Dark')),
                // System follows the phone's own light/dark setting.
                (ThemeMode.system, Text('System')),
              ],
              selected: settings.themeMode,
              onChanged: (mode) => settings.themeMode = mode,
            ),
            ChoiceSetting<bool>(
              icon: Icons.looks_one_outlined,
              title: 'Truth values',
              options: [
                (false, valuesLabel('T', 'F')),
                (true, valuesLabel('1', '0')),
              ],
              selected: settings.useBinary,
              onChanged: (binary) => settings.useBinary = binary,
            ),
            const SearchLimitTile(),
            const Divider(),
            const AiSettings(),
            const Divider(),
            // Points out the gentler, one-at-a-time way to delete first.
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Text(
                'Swipe a saved truth table or argument to the left to delete '
                'it, or delete them all with the options below:',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontStyle: FontStyle.italic,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            const DeleteAllTile<TableLibrary>(noun: 'truth table'),
            const DeleteAllTile<ArgumentLibrary>(noun: 'argument'),
          ],
        ),
      ),
    );
  }
}
