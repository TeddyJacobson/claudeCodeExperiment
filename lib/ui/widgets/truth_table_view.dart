import 'package:flutter/material.dart';

import '../../logic/truth_table.dart';
import '../theme/truth_colors.dart';
import 'relayout_on_font_load.dart';
import 'scrollbar_view.dart';

/// Renders a [TruthTable] as a grid that scrolls sideways when wide.
///
/// Variable columns are shaded, and the columns for the propositions the
/// user entered are highlighted so the final answer stands out from the
/// intermediate steps. True values are green and false values red (see
/// [TruthColors]), and constants in headers are coloured (and shown as
/// 1/0 with [useBinary]) the same way.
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
  ///
  /// Neutral greys only, so the green/red truth values stay readable:
  /// variables get a faint shade, results the strongest one, steps none.
  Color? _columnColor(ColorScheme colors, ColumnKind kind) => switch (kind) {
    ColumnKind.variable => colors.surfaceContainer,
    ColumnKind.step => null,
    ColumnKind.result => colors.surfaceContainerHighest,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final truthColors = TruthColors.of(context);

    Widget cell(InlineSpan content, {Color? color}) => Container(
      color: color,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      alignment: Alignment.center,
      // softWrap: false keeps long headers like "p → q" on one line.
      child: Text.rich(content, softWrap: false),
    );

    final headerStyle = theme.textTheme.titleSmall;
    // Result headers are bold so the answer columns stand out beyond shade.
    final resultHeaderStyle = headerStyle?.copyWith(
      fontWeight: FontWeight.bold,
    );
    final valueStyle = theme.textTheme.bodyLarge;
    final trueStyle = valueStyle?.copyWith(color: truthColors.trueColor);
    final falseStyle = valueStyle?.copyWith(color: truthColors.falseColor);

    // Scrolls sideways so wide tables with many steps fit narrow phone
    // screens; the page around it scrolls vertically.
    return ScrollbarView(
      axis: Axis.horizontal,
      // Room below the table so the scrollbar doesn't cover the last row.
      padding: const EdgeInsets.only(bottom: 12),
      // Re-measure column widths once web fallback fonts (e.g. for →) load.
      child: RelayoutOnFontLoad(
        child: Table(
          defaultColumnWidth: const IntrinsicColumnWidth(),
          border: TableBorder.all(color: colors.outlineVariant),
          children: [
            TableRow(
              children: [
                for (final column in table.columns)
                  cell(
                    truthColors.highlightConstants(
                      column.header,
                      binary: useBinary,
                      style: column.kind == ColumnKind.result
                          ? resultHeaderStyle
                          : headerStyle,
                    ),
                    color: _columnColor(colors, column.kind),
                  ),
              ],
            ),
            for (var row = 0; row < table.rowCount; row++)
              TableRow(
                children: [
                  for (final column in table.columns)
                    cell(
                      TextSpan(
                        text: _format(column.values[row]),
                        style: column.values[row] ? trueStyle : falseStyle,
                      ),
                      color: _columnColor(colors, column.kind),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
