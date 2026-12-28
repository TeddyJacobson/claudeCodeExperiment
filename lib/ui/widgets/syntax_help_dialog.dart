import 'package:flutter/material.dart';

import '../theme/truth_colors.dart';
import 'ruled_table.dart';

/// Rows of the help table: (connective, symbol, ways to type it).
///
/// Keep this in sync with the notation accepted by `logic/lexer.dart`.
const List<(String, String, List<String>)> _rows = [
  ('Not', '¬', ['~', '!', 'not']),
  ('And', '∧', ['&', '&&', '^', r'/\', 'and']),
  ('Or', '∨', ['||', r'\/', 'or']),
  ('XOR', '⊕', ['xor']),
  ('NAND', '↑', ['|', 'nand']),
  ('Implies', '→', ['->', '=>', 'implies']),
  ('If and only if', '↔', ['<->', '<=>', 'iff']),
  ('True / False', 'T  F', ['1', '0', 'true', 'false']),
];

/// Shows a dialog describing the accepted proposition syntax.
///
/// [intro] goes above the symbol table and explains the calling editor
/// (each editor uses its fields differently); the table and the
/// precedence note below it are the same everywhere.
Future<void> showSyntaxHelp(BuildContext context, {required String intro}) {
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      // Narrower side margins than the default 40 so the table has room on
      // phone screens.
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      title: const Text('Writing propositions'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(intro),
            const SizedBox(height: 12),
            const _NotationTable(),
            const SizedBox(height: 12),
            const Text(
              'Precedence (tightest first): ¬, then ∧ and ↑, ∨, ⊕, →, ↔. '
              '→ groups to the right: p → q → r means p → (q → r).',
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
    ),
  );
}

/// Grid of connectives: name, symbol, and what can be typed for it.
class _NotationTable extends StatelessWidget {
  const _NotationTable();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final truthColors = TruthColors.of(context);
    return RuledTable(
      headers: const ['Name', 'Symbol', 'Type'],
      columnWidths: const {
        0: IntrinsicColumnWidth(),
        1: IntrinsicColumnWidth(),
      },
      centered: const {1},
      rows: [
        for (final (name, symbol, typed) in _rows)
          [
            Text(name),
            // T and F keep their green/red constant colours here too.
            Text.rich(
              truthColors.highlightConstants(
                symbol,
                style: theme.textTheme.titleMedium,
              ),
            ),
            // Each alternative wraps as a whole, never mid-symbol.
            Wrap(
              spacing: 10,
              runSpacing: 2,
              children: [
                for (final form in typed)
                  Text(form, style: const TextStyle(fontFamily: 'monospace')),
              ],
            ),
          ],
      ],
    );
  }
}
