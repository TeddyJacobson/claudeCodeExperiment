import 'package:discrete_math_solver/logic/expression.dart';
import 'package:discrete_math_solver/logic/parse_exception.dart';
import 'package:discrete_math_solver/logic/parser.dart';
import 'package:flutter_test/flutter_test.dart';

/// Parses [input] and returns its canonical printed form.
String canonical(String input) => parseProposition(input).toString();

void main() {
  group('notation', () {
    test('ASCII, Unicode and word forms all parse to the same thing', () {
      const expected = '¬p ∧ q ∨ r → s ↔ t';
      expect(canonical('~p & q || r -> s <-> t'), expected);
      expect(canonical('!p && q || r => s <=> t'), expected);
      expect(canonical('not p and q or r implies s iff t'), expected);
      expect(canonical(r'¬p /\ q \/ r ⇒ s ⇔ t'), expected);
    });

    test('constants', () {
      expect(canonical('T & F'), 'T ∧ F');
      expect(canonical('true || 0'), 'T ∨ F');
      expect(parseProposition('t'), isA<Variable>());
    });

    test('multi-character variable names', () {
      expect(parseProposition('p1 & rain_today').variables, {
        'p1',
        'rain_today',
      });
    });
  });

  group('precedence and associativity', () {
    test('and binds tighter than or', () {
      expect(canonical('p || q & r'), 'p ∨ q ∧ r');
      expect(canonical('(p || q) & r'), '(p ∨ q) ∧ r');
    });

    test('implies is right-associative', () {
      final e = parseProposition('p -> q -> r') as Binary;
      expect(e.left, const Variable('p'));
      expect(canonical('(p -> q) -> r'), '(p → q) → r');
    });

    test('redundant parentheses are dropped', () {
      expect(canonical('((p)) & (q)'), 'p ∧ q');
      expect(canonical('~(~p)'), '¬¬p');
      expect(canonical('~(p & q)'), '¬(p ∧ q)');
    });

    test('associative chains stay flat but keep the other grouping', () {
      expect(canonical('p & q & r'), 'p ∧ q ∧ r');
      expect(canonical('p & (q & r)'), 'p ∧ (q ∧ r)');
      expect(canonical('p -> q -> r'), 'p → q → r');
    });
  });

  group('Sheffer stroke (NAND)', () {
    test('symbol and word forms', () {
      expect(canonical('p ↑ q'), 'p ↑ q');
      expect(canonical('p NAND q'), 'p ↑ q');
      expect(canonical('p | q'), 'p ↑ q');
    });

    test('a single | is the Sheffer stroke, a double || is or', () {
      expect(canonical('p | q || r'), 'p ↑ q ∨ r');
      expect(canonical('p||q|r'), 'p ∨ q ↑ r');
    });

    test('binds like ∧, tighter than ∨', () {
      expect(canonical('p || q nand r'), 'p ∨ q ↑ r');
    });

    test('chains are always parenthesised since ↑ is not associative', () {
      expect(canonical('p ↑ q ↑ r'), '(p ↑ q) ↑ r');
      expect(canonical('p ↑ (q ↑ r)'), 'p ↑ (q ↑ r)');
      expect(canonical('p & q ↑ r'), '(p ∧ q) ↑ r');
      expect(canonical('p ↑ q & r'), '(p ↑ q) ∧ r');
    });

    test('evaluates as not-and', () {
      final nand = parseProposition('p ↑ q');
      expect(nand.evaluate({'p': true, 'q': true}), isFalse);
      expect(nand.evaluate({'p': true, 'q': false}), isTrue);
      expect(nand.evaluate({'p': false, 'q': false}), isTrue);
    });
  });

  group('errors', () {
    void expectError(String input, int column) => expect(
      () => parseProposition(input),
      throwsA(isA<ParseException>().having((e) => e.column, 'column', column)),
    );

    test('report a useful position', () {
      expectError('', 0);
      expectError('p &', 3);
      expectError('(p || q', 7);
      expectError('p q', 2);
      expectError('p)', 1);
      expectError('p # q', 2);
    });

    test('over-long input is rejected instead of overflowing the stack', () {
      // At the limit, deep nesting still parses and prints fine.
      final depth = (maxPropositionLength - 1) ~/ 2;
      final nested = '${'(' * depth}p${')' * depth}';
      expect(canonical(nested), 'p');
      expect(
        canonical('~' * (maxPropositionLength - 1) + 'p'),
        hasLength(maxPropositionLength),
      );

      expectError('(' * 100000, maxPropositionLength);
      expectError(List.filled(5000, 'p').join('&'), maxPropositionLength);
    });
  });

  test('expressions are equal exactly when they print the same', () {
    final all = [
      for (final source in [
        'p', 'q', 'T', 'F', '~p', '~~p', '~(p & q)', '~p & q', //
        'p & q', 'q & p', 'p | q', 'p xor q', 'p nand q', 'p -> q', 'p <-> q',
        '(p & q) & r', 'p & (q & r)', '(p -> q) -> r', 'p -> (q -> r)',
        '(p nand q) nand r', 'p nand (q nand r)', '(p & q) nand r',
      ])
        // Twice, so that equal ones are not the same object.
        for (var i = 0; i < 2; i++) parseProposition(source),
    ];
    for (final a in all) {
      for (final b in all) {
        expect(a == b, '$a' == '$b', reason: '$a and $b');
        if (a == b) expect(a.hashCode, b.hashCode);
      }
    }
    expect(parseProposition('~(p & q)').size, 4);
  });

  test('expressions know which connectives they contain', () {
    final formula = parseProposition('~p -> (q xor r)');
    expect(formula.top, Connectives.implies);
    for (final (connective, present) in [
      (Connectives.implies, true),
      (Connectives.not, true),
      (Connectives.xor, true),
      (Connectives.andOr, false),
      (Connectives.iff, false),
      (Connectives.nand, false),
    ]) {
      expect(formula.connectives.overlaps(connective), present);
    }
  });
}
