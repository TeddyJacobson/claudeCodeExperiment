import 'package:flutter/material.dart';

import '../models/api_key_store.dart';
import '../models/app_settings.dart';
import '../models/argument_library.dart';
import '../models/notifier_scope.dart';
import '../screens/comparison_screen.dart';
import 'api_key_tile.dart';
import 'choice_setting.dart';
import 'confirm_removal.dart';

/// The Gen AI part of Settings: the switch that turns it all on and, once it
/// is, the API key and what to use Claude for.
class AiSettings extends StatelessWidget {
  const AiSettings({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = AppSettings.of(context);
    final hasApiKey = NotifierScope.of<ApiKeyStore>(context).key != null;

    // Everything Claude does needs a key, so without one a setting is greyed
    // out and says so.
    Widget about(String text) =>
        Text(hasApiKey ? text : 'Add an API key first');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
            subtitle: about(
              'Adds a button that sends a proof to Claude to explain',
            ),
            value: settings.explainProofs && hasApiKey,
            onChanged: hasApiKey ? (on) => settings.explainProofs = on : null,
          ),
          ChoiceSetting<bool>(
            icon: Icons.route_outlined,
            title: 'Find proofs with',
            options: const [(false, Text('Solver')), (true, Text('Claude'))],
            selected: settings.claudeProofs && hasApiKey,
            onChanged: hasApiKey
                ? (claude) => settings.claudeProofs = claude
                : null,
          ),
          ListTile(
            enabled: hasApiKey,
            leading: const Icon(Icons.speed_outlined),
            title: const Text('Compare the solver and Claude'),
            subtitle: about('Test their speed and accuracy'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => const ComparisonScreen()),
            ),
          ),
        ],
      ],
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
    final confirmed = await confirmRemoval(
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
