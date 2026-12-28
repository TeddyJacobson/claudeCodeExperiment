/// Builds truth tables for one or more propositions.
library;

import 'expression.dart';

/// How a proposition behaves across every row of its truth table.
enum Classification {
  /// True in every row.
  tautology('Tautology'),

  /// False in every row.
  contradiction('Contradiction'),

  /// True in some rows and false in others.
  contingency('Contingency');

  const Classification(this.label);

  final String label;

  /// Classifies a column of truth values.
  static Classification of(List<bool> values) {
    if (values.every((v) => v)) return tautology;
    if (values.every((v) => !v)) return contradiction;
    return contingency;
  }
}

/// What role a column plays in the table (used for styling).
enum ColumnKind {
  /// An atomic proposition (input column).
  variable,

  /// An intermediate sub-expression shown as a working step.
  step,

  /// One of the propositions the user actually entered.
  result,
}

/// A single column of a truth table.
class TruthTableColumn {
  const TruthTableColumn({
    required this.header,
    required this.kind,
    required this.values,
  });

  /// Text shown at the top of the column, e.g. `p ∧ q`.
  final String header;

  final ColumnKind kind;

  /// One value per row, top to bottom.
  final List<bool> values;

  /// Tautology / contradiction / contingency for this column.
  Classification get classification => Classification.of(values);
}

/// A fully evaluated truth table.
class TruthTable {
  TruthTable._(this.variables, this.columns);

  /// Largest number of distinct variables we will tabulate.
  ///
  /// 2^12 = 4096 rows is already more than anyone wants to scroll through,
  /// and keeps the UI responsive on phones.
  static const int maxVariables = 12;

  /// Atomic propositions, in column order.
  final List<String> variables;

  /// Variable columns first, then step/result columns.
  final List<TruthTableColumn> columns;

  int get rowCount => columns.isEmpty ? 0 : columns.first.values.length;

  /// Columns for the propositions the user entered (not variables/steps).
  Iterable<TruthTableColumn> get resultColumns =>
      columns.where((c) => c.kind == ColumnKind.result);

  /// Builds the table for [propositions].
  ///
  /// * Variables are sorted alphabetically (p, q, r, ...).
  /// * Rows follow the textbook convention: the first row is all True and
  ///   the right-most variable alternates fastest.
  /// * When [showSteps] is true, every compound sub-expression gets its own
  ///   column before the final result, so the work can be followed step by
  ///   step. Repeated sub-expressions only appear once.
  ///
  /// Throws an [ArgumentError] if more than [maxVariables] variables are used.
  factory TruthTable.build(
    List<Expression> propositions, {
    bool showSteps = true,
  }) {
    final variables = variablesOf(propositions);
    final assignments = allAssignments(variables);

    // Decide which expressions get columns, de-duplicating as we go.
    // A proposition the user typed is always a result column, even if it
    // also appears as a step inside another proposition.
    final results = propositions.toSet();
    final ordered = <Expression>{};
    for (final proposition in propositions) {
      if (showSteps) ordered.addAll(proposition.compoundSubexpressions);
      ordered.add(proposition);
    }

    final columns = <TruthTableColumn>[
      for (final name in variables)
        TruthTableColumn(
          header: name,
          kind: ColumnKind.variable,
          values: [for (final row in assignments) row[name]!],
        ),
      for (final expression in ordered)
        // Only a typed proposition can be a bare variable here, and that
        // variable already has its own column.
        if (expression is! Variable)
          TruthTableColumn(
            header: expression.toString(),
            kind: results.contains(expression)
                ? ColumnKind.result
                : ColumnKind.step,
            values: [for (final row in assignments) expression.evaluate(row)],
          ),
    ];

    return TruthTable._(variables, columns);
  }

  /// Every variable used by [propositions], sorted.
  ///
  /// Throws an [ArgumentError] if there are more than [maxVariables].
  static List<String> variablesOf(List<Expression> propositions) {
    final variables = {for (final p in propositions) ...p.variables}.toList()
      ..sort();
    if (variables.length > maxVariables) {
      throw ArgumentError(
        'Too many variables (${variables.length}); '
        'the limit is $maxVariables.',
      );
    }
    return variables;
  }

  /// Every combination of truth values for [variables], in table order.
  static List<Map<String, bool>> allAssignments(List<String> variables) {
    final n = variables.length;
    return [
      for (var row = 0; row < (1 << n); row++)
        {
          for (var i = 0; i < n; i++)
            // Bit (n-1-i) of the row index decides variable i; a 0 bit means
            // True so the table starts with an all-True row.
            variables[i]: (row >> (n - 1 - i)) & 1 == 0,
        },
    ];
  }
}
