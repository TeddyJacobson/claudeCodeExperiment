import 'package:flutter/material.dart';

import '../models/app_settings.dart';
import '../models/table_library.dart';
import '../theme/truth_colors.dart';

/// App-wide choices: theme (light, dark, or the phone's default) and how
/// truth values are shown (T/F or 1/0), plus deleting all saved tables.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  /// "1 saved truth table" / "3 saved truth tables".
  static String _savedTables(int count) =>
      '$count saved truth ${count == 1 ? 'table' : 'tables'}';

  /// Asks for confirmation, then deletes every saved truth table.
  Future<void> _confirmDeleteAll(
    BuildContext context,
    TableLibrary library,
  ) async {
    final count = library.tables.length;
    final colors = Theme.of(context).colorScheme;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: Icon(Icons.warning_amber_rounded, color: colors.error),
        title: const Text('Delete all truth tables?'),
        content: Text(
          'All ${_savedTables(count)} will be permanently deleted from this '
          "device. You will lose all of this data and it can't be undone.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: colors.error,
              foregroundColor: colors.onError,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete all'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    library.deleteAll();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Deleted all truth tables')));
  }

  @override
  Widget build(BuildContext context) {
    final settings = AppSettings.of(context);
    final truthColors = TruthColors.of(context);
    final library = TableLibrary.of(context);
    final count = library.tables.length;
    // Red while there is something to delete; null lets the disabled row
    // grey out normally.
    final error = count > 0 ? Theme.of(context).colorScheme.error : null;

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
          const Divider(),
          // Destructive, so it is red and always asks first. Disabled when
          // there is nothing to delete.
          ListTile(
            enabled: count > 0,
            leading: Icon(Icons.delete_forever_outlined, color: error),
            title: Text(
              'Delete all truth tables',
              style: TextStyle(color: error),
            ),
            subtitle: Text(
              count == 0 ? 'No saved truth tables' : _savedTables(count),
            ),
            onTap: () => _confirmDeleteAll(context, library),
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
