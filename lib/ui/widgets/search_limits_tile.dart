import 'package:flutter/material.dart';

import '../../logic/proof_search.dart';
import '../models/app_settings.dart';
import '../utils/format_count.dart';

String _size(double factor) =>
    factor == 1 ? 'Normal' : '${(factor * 100).round()}%';

/// The Settings row for how far the hMax search looks; tapping it opens a
/// dialog to change that.
class SearchLimitsTile extends StatelessWidget {
  const SearchLimitsTile({super.key});

  @override
  Widget build(BuildContext context) {
    final limits = AppSettings.of(context).searchLimits;
    return ListTile(
      leading: const Icon(Icons.manage_search),
      title: const Text('hMax search limits'),
      subtitle: Text(
        limits == const SearchLimits()
            ? 'Default'
            : '${formatCount(limits.formulas)} formulas, '
                  'size ${_size(limits.sizeFactor).toLowerCase()}',
      ),
      trailing: const Icon(Icons.edit_outlined),
      onTap: () => showDialog<void>(
        context: context,
        builder: (_) => const _SearchLimitsDialog(),
      ),
    );
  }
}

/// Changes apply (and are saved) as the sliders move.
class _SearchLimitsDialog extends StatelessWidget {
  const _SearchLimitsDialog();

  @override
  Widget build(BuildContext context) {
    final settings = AppSettings.of(context);
    final limits = settings.searchLimits;
    return AlertDialog(
      title: const Text('hMax search limits'),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            _OptionSlider<int>(
              title: 'Formulas to try',
              about:
                  'More can find proofs of harder arguments, but takes longer '
                  'when there is none to find.',
              options: AppSettings.formulaOptions,
              label: formatCount,
              value: limits.formulas,
              onChanged: (formulas) => settings.searchLimits = SearchLimits(
                formulas: formulas,
                sizeFactor: limits.sizeFactor,
              ),
            ),
            const SizedBox(height: 16),
            _OptionSlider<double>(
              title: 'Largest formula',
              about:
                  'Larger ones use up the formulas to try faster, so raise '
                  'both together.',
              options: AppSettings.sizeFactorOptions,
              label: _size,
              value: limits.sizeFactor,
              onChanged: (factor) => settings.searchLimits = SearchLimits(
                formulas: limits.formulas,
                sizeFactor: factor,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: limits == const SearchLimits()
              ? null
              : () => settings.searchLimits = const SearchLimits(),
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

/// A slider that stops only at [options].
class _OptionSlider<T> extends StatelessWidget {
  const _OptionSlider({
    required this.title,
    required this.about,
    required this.options,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String about;
  final List<T> options;
  final String Function(T) label;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$title: ${label(value)}',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        Slider(
          value: options.indexOf(value).toDouble(),
          max: options.length - 1,
          divisions: options.length - 1,
          semanticFormatterCallback: (i) => label(options[i.round()]),
          onChanged: (i) {
            final option = options[i.round()];
            if (option != value) onChanged(option);
          },
        ),
        Text(about, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
