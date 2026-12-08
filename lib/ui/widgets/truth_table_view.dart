import 'package:flutter/material.dart';

import '../../logic/truth_table.dart';

/// Renders a [TruthTable] as a grid that scrolls in both directions.
///
/// Variable columns are shaded, and the columns for the propositions the
/// user entered are highlighted so the final answer stands out from the
/// intermediate steps.
class TruthTableView extends StatelessWidget {
  const TruthTableView({
    super.key,
    required this.table,
    this.useBinary = false,
  });

  final TruthTable table;

  /// Show 1/0 instead of T/F.
  final bool useBinary;

  String _format(bool value) =>
      useBinary ? (value ? '1' : '0') : (value ? 'T' : 'F');

  /// Background colour for a column, based on its role.
  Color? _columnColor(ColorScheme colors, ColumnKind kind) => switch (kind) {
        ColumnKind.variable => colors.surfaceContainerHighest,
        ColumnKind.step => null,
        ColumnKind.result => colors.primaryContainer,
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final border = BorderSide(color: colors.outlineVariant);

    Widget cell(String text, {TextStyle? style, Color? color}) => Container(
          color: color,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          alignment: Alignment.center,
          // softWrap: false keeps long headers like "p → q" on one line.
          child: Text(text, style: style, softWrap: false),
        );

    final headerStyle = theme.textTheme.titleSmall;
    final valueStyle = theme.textTheme.bodyLarge;
    final falseStyle = valueStyle?.copyWith(color: colors.error);

    // Vertical scroll on the outside, horizontal on the inside, so wide
    // tables with many steps work on narrow phone screens.
    return Scrollbar(
      child: SingleChildScrollView(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Table(
            defaultColumnWidth: const IntrinsicColumnWidth(),
            border: TableBorder(
              verticalInside: border,
              horizontalInside: border,
              top: border,
              bottom: border,
              left: border,
              right: border,
            ),
            children: [
              TableRow(children: [
                for (final column in table.columns)
                  cell(
                    column.header,
                    style: headerStyle,
                    color: _columnColor(colors, column.kind),
                  ),
              ]),
              for (var row = 0; row < table.rowCount; row++)
                TableRow(children: [
                  for (final column in table.columns)
                    cell(
                      _format(column.values[row]),
                      style: column.values[row] ? valueStyle : falseStyle,
                      color: _columnColor(colors, column.kind),
                    ),
                ]),
            ],
          ),
        ),
      ),
    );
  }
}
