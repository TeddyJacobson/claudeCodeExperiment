import 'package:flutter/material.dart';

import '../../logic/proof_search.dart';
import '../models/app_settings.dart';
import '../utils/format_count.dart';

/// The Settings row for how far the proof search looks; tapping it opens a
/// dialog to change that.
class SearchLimitTile extends StatelessWidget {
  const SearchLimitTile({super.key});

  @override
  Widget build(BuildContext context) {
    final limit = AppSettings.of(context).searchLimit;
    return ListTile(
      leading: const Icon(Icons.manage_search),
      title: const Text('Proof Search Limit'),
      subtitle: Text(
        '${formatCount(limit)} formulas'
        '${limit == defaultSearchLimit ? ' (default)' : ''}',
      ),
      trailing: const Icon(Icons.edit_outlined),
      onTap: () => showDialog<void>(
        context: context,
        builder: (_) => const _SearchLimitDialog(),
      ),
    );
  }
}

/// One slider; changes apply (and are saved) as it moves.
///
/// There is no setting for how large formulas may get: letting them grow
/// past what the argument needs was measured to find fewer proofs, whatever
/// the number of formulas.
class _SearchLimitDialog extends StatelessWidget {
  const _SearchLimitDialog();

  @override
  Widget build(BuildContext context) {
    const options = AppSettings.searchLimitOptions;
    final settings = AppSettings.of(context);
    final limit = settings.searchLimit;
    return AlertDialog(
      title: const Text('Proof Search Limit'),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'By default, the Direct Proof Solver uses a variation on '
              "Dijkstra's algorithm. Starting from the premises, it tries the "
              'formula with the lowest score next: the steps taken to reach '
              'it plus its size. (From there, additional nuances in the '
              'implementation speed up the search and enable more arguments '
              'to be proven.)\n\n'
              'This setting changes how many formulas it tries before giving '
              'up. A higher limit can prove harder arguments, but may take '
              'longer.',
            ),
            const SizedBox(height: 8),
            // Stops only at the options.
            Slider(
              value: options.indexOf(limit).toDouble(),
              max: options.length - 1,
              divisions: options.length - 1,
              semanticFormatterCallback: (i) =>
                  '${formatCount(options[i.round()])} formulas',
              onChanged: (i) => settings.searchLimit = options[i.round()],
            ),
            Text(
              'Formulas to try: ${formatCount(limit)}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: limit == defaultSearchLimit
              ? null
              : () => settings.searchLimit = defaultSearchLimit,
          child: const Text('Reset to default'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Done'),
        ),
      ],
    );
  }
}
