import 'dart:math';

import 'package:flutter/material.dart';

/// A table with every cell ruled off and a shaded, bold header row, so on a
/// narrow phone it is always clear which entry belongs to which row.
///
/// Used for the syntax help, the rules list, proofs, and the comparison of the
/// solver and Claude.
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

/// Like [FlexColumnWidth], but on a narrow phone (or with a large font size)
/// the column takes up to half the table before it splits a word in two.
class WordFlexColumnWidth extends FlexColumnWidth {
  const WordFlexColumnWidth([super.value]);

  @override
  double minIntrinsicWidth(Iterable<RenderBox> cells, double containerWidth) {
    final longestWord = cells.fold(
      0.0,
      (width, cell) => max(width, cell.getMinIntrinsicWidth(double.infinity)),
    );
    return min(longestWord, containerWidth / 2);
  }

  @override
  double maxIntrinsicWidth(Iterable<RenderBox> cells, double containerWidth) =>
      minIntrinsicWidth(cells, containerWidth);
}
