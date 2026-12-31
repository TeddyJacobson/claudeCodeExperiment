import 'package:flutter/material.dart';

import '../models/api_key_store.dart';
import '../models/app_settings.dart';
import '../models/argument_library.dart';
import '../models/notifier_scope.dart';
import '../models/saved_library.dart';
import '../models/table_library.dart';
import '../theme/truth_colors.dart';
import '../widgets/api_key_tile.dart';
import '../widgets/scrollbar_view.dart';
import '../widgets/search_limits_tile.dart';
import 'comparison_screen.dart';

/// App-wide choices: theme (light, dark, or the phone's default) and how
/// truth values are shown (T/F or 1/0), the search limits, the opt-in Gen AI features, and
/// deleting all saved items.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = AppSettings.of(context);
    final hasApiKey = NotifierScope.of<ApiKeyStore>(context).key != null;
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
            _ChoiceSetting<ThemeMode>(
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
            const SearchLimitsTile(),
            const Divider(),
            SwitchListTile(
              secondary: const Icon(Icons.auto_awesome_outlined),
              title: const Text('Gen AI features'),
              subtitle: const Text('Use Claude with your own API key'),
              value: settings.aiEnabled,
              onChanged: (on) => _setAi(context, on),
            ),
            // Everything else about AI stays out of the way until it is on.
            if (settings.aiEnabled) ...[
              const ApiKeyTile(),
              SwitchListTile(
                secondary: const Icon(Icons.school_outlined),
                title: const Text('Explain proofs'),
                subtitle: Text(
                  hasApiKey
                      ? 'Adds a button that sends a proof to Claude to explain'
                      : 'Add an API key first',
                ),
                value: settings.explainProofs && hasApiKey,
                onChanged: hasApiKey
                    ? (on) => settings.explainProofs = on
                    : null,
              ),
              _ChoiceSetting<bool>(
                icon: Icons.route_outlined,
                title: 'Find proofs with',
                options: const [(false, Text('hMax')), (true, Text('Claude'))],
                selected: settings.claudeProofs && hasApiKey,
                // Needs a key, like the switch above.
                onChanged: hasApiKey
                    ? (claude) => settings.claudeProofs = claude
                    : null,
              ),
              ListTile(
                enabled: hasApiKey,
                leading: const Icon(Icons.speed_outlined),
                title: const Text('Compare hMax and Claude'),
                subtitle: Text(
                  hasApiKey
                      ? 'Test their speed and accuracy'
                      : 'Add an API key first',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => const ComparisonScreen(),
                  ),
                ),
              ),
            ],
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
            const _DeleteAllTile<TableLibrary>(noun: 'truth table'),
            const _DeleteAllTile<ArgumentLibrary>(noun: 'argument'),
          ],
        ),
      ),
    );
  }
}

/// Turns Gen AI features on or off. Off also removes the proofs Claude wrote
/// from saved arguments, so it asks first if there are any.
Future<void> _setAi(BuildContext context, bool on) async {
  final settings = AppSettings.read(context);
  final library = NotifierScope.read<ArgumentLibrary>(context);
  final count = library.provedByClaude.length;
  if (!on && count > 0) {
    final confirmed = await _confirmRemoval(
      context,
      title: 'Turn off Gen AI features?',
      message: count == 1
          ? 'The proof Claude deduced for 1 saved argument will be '
                'permanently removed. The argument itself stays.'
          : 'The proofs Claude deduced for $count saved arguments will be '
                'permanently removed. The arguments themselves stay.',
      action: 'Turn off',
    );
    if (!confirmed) return;
    library.removeClaudeProofs();
  }
  settings.aiEnabled = on;
}

/// Warns that something will be lost for good; true if the user goes ahead
/// by tapping [action].
Future<bool> _confirmRemoval(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
}) async {
  final colors = Theme.of(context).colorScheme;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      icon: Icon(Icons.warning_amber_rounded, color: colors.error),
      title: Text(title),
      content: Text(message),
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
          child: Text(action),
        ),
      ],
    ),
  );
  return confirmed ?? false;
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

/// Deletes every item in library [L] after a warning. Destructive, so it is
/// red and always asks first; disabled when there is nothing to delete.
class _DeleteAllTile<L extends SavedLibrary> extends StatelessWidget {
  const _DeleteAllTile({required this.noun});

  /// What the library holds, singular ("truth table").
  final String noun;

  /// "1 truth table" style wording: [noun], made plural unless [count] is 1.
  String _nouns(int count) => count == 1 ? noun : '${noun}s';

  /// Asks for confirmation, then deletes everything.
  Future<void> _confirm(BuildContext context, L library) async {
    final count = library.items.length;
    final confirmed = await _confirmRemoval(
      context,
      title: 'Delete all ${_nouns(2)}?',
      message:
          'All $count saved ${_nouns(count)} will be permanently deleted '
          "from this device. You will lose all of this data and it can't be "
          'undone.',
      action: 'Delete all',
    );
    if (!confirmed || !context.mounted) return;
    library.deleteAll();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('Deleted all ${_nouns(2)}')));
  }

  @override
  Widget build(BuildContext context) {
    final library = NotifierScope.of<L>(context);
    final count = library.items.length;
    // Red while there is something to delete; null lets the disabled row
    // grey out normally.
    final error = count > 0 ? Theme.of(context).colorScheme.error : null;
    return ListTile(
      enabled: count > 0,
      leading: Icon(Icons.delete_forever_outlined, color: error),
      title: Text('Delete all ${_nouns(2)}', style: TextStyle(color: error)),
      subtitle: Text(
        count == 0 ? 'No saved ${_nouns(2)}' : '$count saved ${_nouns(count)}',
      ),
      onTap: () => _confirm(context, library),
    );
  }
}
