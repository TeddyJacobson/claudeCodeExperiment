import 'package:discrete_math_solver/logic/parser.dart';
import 'package:discrete_math_solver/logic/validity.dart';
import 'package:flutter_test/flutter_test.dart';

Validity check(List<String> premises, String conclusion) => checkValidity([
  for (final p in premises) parseProposition(p),
], parseProposition(conclusion));

void main() {
  test('classic valid forms', () {
    expect(check(['p -> q', 'p'], 'q'), isA<Valid>()); // modus ponens
    expect(check(['p -> q', '~q'], '~p'), isA<Valid>()); // modus tollens
    expect(check(['p -> q', 'q -> r'], 'p -> r'), isA<Valid>());
    expect(check(['p || q', '~p'], 'q'), isA<Valid>());
    expect(check(['~(p || q)'], '~p & ~q'), isA<Valid>());
  });

  test('invalid arguments give a counterexample', () {
    // Affirming the consequent: p false, q true.
    final result = check(['p -> q', 'q'], 'p');
    expect(result, isA<Invalid>());
    expect((result as Invalid).counterexample, {'p': false, 'q': true});
  });

  test('the counterexample covers variables only in the conclusion', () {
    final result = check(['p'], 'q') as Invalid;
    expect(result.counterexample, {'p': true, 'q': false});
  });

  test('inconsistent premises make any conclusion follow', () {
    expect(check(['p', '~p'], 'q'), isA<Valid>());
  });

  test('no premises: valid only for a tautology', () {
    expect(check([], 'p || ~p'), isA<Valid>());
    expect(check([], 'p'), isA<Invalid>());
  });

  test('too many variables is rejected', () {
    final names = [for (var i = 0; i < 13; i++) 'v$i'];
    expect(() => check(names, 'q'), throwsArgumentError);
  });
}
