import 'package:flutter/material.dart';

import '../../logic/rules.dart';
import '../theme/truth_colors.dart';
import 'ruled_table.dart';

/// Shows every rule the proof search may use, as written in a textbook.
///
/// Read straight from `logic/rules.dart`, so the list always matches what
/// the solver actually does. [useBinary] shows T/F as 1/0.
Future<void> showRules(BuildContext context, {bool useBinary = false}) {
  // Some rules are stored as two one-way halves; list each name once.
  final replacements = <String, List<String>>{
    for (final rule in replacementRules) rule.name: rule.forms,
  };
  return showDialog<void>(
    context: context,
    builder: (context) {
      final theme = Theme.of(context);
      final truthColors = TruthColors.of(context);

      // One line when it fits; otherwise breaks only before ∴ or ≡
      // ("p → q,  q → r" over "∴  p → r"), never mid-formula.
      Widget form(String text) {
        final at = text.indexOf(RegExp('[∴≡]'));
        final parts = at < 0
            ? [text]
            : [text.substring(0, at).trim(), text.substring(at)];
        return Wrap(
          spacing: 6,
          children: [
            for (final part in parts)
              Text.rich(
                truthColors.highlightConstants(part, binary: useBinary),
              ),
          ],
        );
      }

      Widget section(String title, String about, List<List<Widget>> rows) =>
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: theme.textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(about),
              const SizedBox(height: 8),
              RuledTable(
                headers: const ['Rule', 'Form'],
                // Names wrap; forms get the most room.
                columnWidths: const {
                  0: FlexColumnWidth(2),
                  1: FlexColumnWidth(3),
                },
                rows: rows,
              ),
            ],
          );

      return AlertDialog(
        // Narrower side margins than the default 40 so the tables have room
        // on phone screens.
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        title: const Text('Rules'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              section(
                'Rules of inference',
                'From the lines before ∴, write the line after it. They '
                    'apply to whole lines only.',
                [
                  for (final rule in inferenceRules)
                    [Text(rule.name), form(rule.form)],
                ],
              ),
              const SizedBox(height: 16),
              section(
                'Rules of replacement',
                'Either side of ≡ may replace the other, anywhere inside '
                    'a line.',
                [
                  for (final MapEntry(key: name, value: forms)
                      in replacements.entries)
                    [
                      Text(name),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 4,
                        children: [for (final f in forms) form(f)],
                      ),
                    ],
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      );
    },
  );
}
