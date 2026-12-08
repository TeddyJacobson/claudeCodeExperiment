import 'package:discrete_math_solver/logic/parser.dart';
import 'package:discrete_math_solver/logic/truth_table.dart';
import 'package:flutter_test/flutter_test.dart';

/// Builds a table from [source], one proposition per line.
TruthTable build(String source, {bool showSteps = true}) => TruthTable.build(
      source.split('\n').map(parseProposition).toList(),
      showSteps: showSteps,
    );

void main() {
  test('rows start all-true and variables are sorted', () {
    final table = build('q -> p');
    expect(table.variables, ['p', 'q']);
    expect(table.rowCount, 4);
    expect(table.columns[0].values, [true, true, false, false]); // p
    expect(table.columns[1].values, [true, false, true, false]); // q
    expect(table.columns.last.values, [true, true, false, true]); // q → p
  });

  test('step columns appear before the result, without duplicates', () {
    final table = build('(p & q) || ~(p & q)');
    expect(
      table.columns.map((c) => c.header),
      ['p', 'q', 'p ∧ q', '¬(p ∧ q)', 'p ∧ q ∨ ¬(p ∧ q)'],
    );
    expect(table.columns.last.kind, ColumnKind.result);
    expect(table.columns[2].kind, ColumnKind.step);
  });

  test('showSteps: false keeps only variables and results', () {
    final table = build('(p & q) || r', showSteps: false);
    expect(table.columns.map((c) => c.header), ['p', 'q', 'r', 'p ∧ q ∨ r']);
  });

  test('classification', () {
    final table = build('p || ~p\np & ~p\np -> q');
    expect(
      table.resultColumns.map((c) => c.classification),
      [
        Classification.tautology,
        Classification.contradiction,
        Classification.contingency,
      ],
    );
  });

  test('a lone variable proposition reuses its variable column', () {
    expect(build('p').columns, hasLength(1));
  });

  test('constant-only propositions produce a single row', () {
    final table = build('T -> F');
    expect(table.rowCount, 1);
    expect(table.columns.single.values, [false]);
  });

  test('too many variables is rejected', () {
    final source = List.generate(13, (i) => 'p$i').join(' & ');
    expect(() => build(source), throwsArgumentError);
  });
}
