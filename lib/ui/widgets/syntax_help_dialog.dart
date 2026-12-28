import 'package:flutter/material.dart';

import '../theme/truth_colors.dart';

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
///
/// Every cell is ruled off and the header row is shaded, so on a narrow
/// phone screen it is always clear which entry belongs to which connective.
class _NotationTable extends StatelessWidget {
  const _NotationTable();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final truthColors = TruthColors.of(context);
    final headerStyle = theme.textTheme.labelLarge?.copyWith(
      fontWeight: FontWeight.bold,
    );

    Widget cell(Widget child, {bool center = false}) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: center ? Center(child: child) : child,
    );

    return Table(
      border: TableBorder.all(
        color: colors.outlineVariant,
        borderRadius: BorderRadius.circular(8),
      ),
      columnWidths: const {
        0: IntrinsicColumnWidth(),
        1: IntrinsicColumnWidth(),
      },
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      children: [
        TableRow(
          decoration: BoxDecoration(color: colors.surfaceContainerHighest),
          children: [
            cell(Text('Name', style: headerStyle)),
            cell(Text('Symbol', style: headerStyle), center: true),
            cell(Text('Type', style: headerStyle)),
          ],
        ),
        for (final (name, symbol, typed) in _rows)
          TableRow(
            children: [
              cell(Text(name)),
              // T and F keep their green/red constant colours here too.
              cell(
                Text.rich(
                  truthColors.highlightConstants(
                    symbol,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                center: true,
              ),
              // Each alternative wraps as a whole, never mid-symbol.
              cell(
                Wrap(
                  spacing: 10,
                  runSpacing: 2,
                  children: [
                    for (final form in typed)
                      Text(
                        form,
                        style: const TextStyle(fontFamily: 'monospace'),
                      ),
                  ],
                ),
              ),
            ],
          ),
      ],
    );
  }
}
