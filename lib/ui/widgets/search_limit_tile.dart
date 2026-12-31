import 'package:flutter/material.dart';

import '../../logic/proof_search.dart';
import '../models/app_settings.dart';
import '../utils/format_count.dart';

/// The Settings row for how far the hMax search looks; tapping it opens a
/// dialog to change that.
class SearchLimitTile extends StatelessWidget {
  const SearchLimitTile({super.key});

  @override
  Widget build(BuildContext context) {
    final limit = AppSettings.of(context).searchLimit;
    return ListTile(
      leading: const Icon(Icons.manage_search),
      title: const Text('hMax search limit'),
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
    final theme = Theme.of(context);
    final settings = AppSettings.of(context);
    final limit = settings.searchLimit;
    return AlertDialog(
      title: const Text('hMax search limit'),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'A higher limit can prove harder arguments, but takes longer '
              'when there is no proof to find.',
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
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              'Largest formula: set automatically to fit the argument',
              style: theme.textTheme.bodySmall,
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
