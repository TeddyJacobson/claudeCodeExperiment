import 'package:flutter/material.dart';

/// A table with every cell ruled off and a shaded, bold header row, so on a
/// narrow phone it is always clear which entry belongs to which row.
///
/// Used for the syntax help, the rules list, and proofs.
class RuledTable extends StatelessWidget {
  const RuledTable({
    super.key,
    required this.headers,
    required this.rows,
    this.columnWidths,
    this.centered = const {},
  });

  final List<String> headers;

  /// One widget per column in each row.
  final List<List<Widget>> rows;

  /// As for [Table.columnWidths]; columns left out share the rest.
  final Map<int, TableColumnWidth>? columnWidths;

  /// Indexes of columns whose cells (header included) are centred.
  final Set<int> centered;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final headerStyle = theme.textTheme.labelLarge?.copyWith(
      fontWeight: FontWeight.bold,
    );

    Widget cell(int column, Widget child) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: centered.contains(column) ? Center(child: child) : child,
    );

    return Table(
      border: TableBorder.all(
        color: colors.outlineVariant,
        borderRadius: BorderRadius.circular(8),
      ),
      columnWidths: columnWidths,
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      children: [
        TableRow(
          decoration: BoxDecoration(color: colors.surfaceContainerHighest),
          children: [
            for (final (i, header) in headers.indexed)
              cell(i, Text(header, style: headerStyle)),
          ],
        ),
        for (final row in rows)
          TableRow(
            children: [for (final (i, child) in row.indexed) cell(i, child)],
          ),
      ],
    );
  }
}
