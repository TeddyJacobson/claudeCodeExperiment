import 'package:flutter/material.dart';

/// Rows of the help table: (connective, symbol, what you can type).
///
/// Keep this in sync with the notation accepted by `logic/lexer.dart`.
const List<(String, String, String)> _rows = [
  ('Not', '¬', '~  !  not'),
  ('And', '∧', '&  &&  ^  /\\  and'),
  ('Or', '∨', '||  \\/  or'),
  ('Exclusive or', '⊕', 'xor'),
  ('Sheffer stroke (NAND)', '↑', '|  nand'),
  ('Implies', '→', '->  =>  implies'),
  ('If and only if', '↔', '<->  <=>  iff'),
  ('True / False', 'T  F', '1  0  true  false'),
];

/// Shows a dialog describing the accepted proposition syntax.
Future<void> showSyntaxHelp(BuildContext context) {
  final textTheme = Theme.of(context).textTheme;
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Writing propositions'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Variables are names like p, q, r or p1. '
              'Use "Add proposition" (or press Enter) to compare several '
              'propositions in one table.',
            ),
            const SizedBox(height: 12),
            Table(
              columnWidths: const {
                0: IntrinsicColumnWidth(),
                1: IntrinsicColumnWidth(),
              },
              children: [
                for (final (name, symbol, typed) in _rows)
                  TableRow(children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(0, 4, 12, 4),
                      child: Text(name),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(0, 4, 12, 4),
                      child: Text(symbol, style: textTheme.titleMedium),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text(
                        typed,
                        style: const TextStyle(fontFamily: 'monospace'),
                      ),
                    ),
                  ]),
              ],
            ),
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
