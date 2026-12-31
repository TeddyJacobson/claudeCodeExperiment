import 'dart:math';

import 'package:discrete_math_solver/logic/expression.dart';
import 'package:discrete_math_solver/logic/parser.dart';
import 'package:discrete_math_solver/logic/rules.dart';
import 'package:discrete_math_solver/logic/validity.dart';
import 'package:flutter_test/flutter_test.dart';

Expression e(String text) => parseProposition(text);

InferenceRule inference(String name) =>
    inferenceRules.firstWhere((r) => r.name == name);

/// Every line any replacement rule called [name] makes from [line].
Set<Expression> replace(String name, String line) => {
  for (final rule in replacementRules.where((r) => r.name == name))
    ...rule.applyAnywhere(e(line)),
};

Set<Expression> infer(
  String name,
  List<String> lines, {
  Set<String> targets = const {},
}) => inference(name)
    .derive(
      [for (final l in lines) e(l)],
      targets: {for (final t in targets) e(t)},
    )
    .toSet();

/// A random formula over p, q, and r, at most [depth] connectives deep.
Expression randomFormula(Random random, int depth) {
  if (depth == 0 || random.nextInt(4) == 0) {
    final atoms = [
      const Variable('p'),
      const Variable('q'),
      const Variable('r'),
      const Constant(true),
      const Constant(false),
    ];
    // Constants are rarer than variables.
    return atoms[random.nextInt(10) < 9
        ? random.nextInt(3)
        : 3 + random.nextInt(2)];
  }
  if (random.nextInt(5) == 0) return Not(randomFormula(random, depth - 1));
  final op =
      BinaryOperator.values[random.nextInt(BinaryOperator.values.length)];
  return Binary(
    op,
    randomFormula(random, depth - 1),
    randomFormula(random, depth - 1),
  );
}

bool entails(List<Expression> premises, Expression conclusion) =>
    checkValidity(premises, conclusion) is Valid;

void main() {
  group('rules of inference', () {
    test('each gives the textbook result', () {
      expect(infer('Modus ponens', ['p -> q', 'p']), {e('q')});
      expect(infer('Modus tollens', ['p -> q', '~q']), {e('~p')});
      expect(infer('Hypothetical syllogism', ['p -> q', 'q -> r']), {
        e('p -> r'),
      });
      expect(infer('Disjunctive syllogism', ['p || q', '~p']), {e('q')});
      expect(infer('Disjunctive syllogism', ['p || q', '~q']), {e('p')});
      expect(infer('Constructive dilemma', ['(p -> q) & (r -> s)', 'p || r']), {
        e('q || s'),
      });
      expect(infer('Resolution', ['p || q', '~p || r']), {e('q || r')});
      expect(infer('Simplification', ['p & q']), {e('p'), e('q')});
      expect(infer('Conjunction', ['p', 'q'], targets: {'p & q'}), {
        e('p & q'),
      });
      // Only builds disjunctions it was asked for.
      expect(infer('Addition', ['p'], targets: {'p || q', 'q || r', 'q'}), {
        e('p || q'),
      });
    });

    test('nothing is derived when the lines do not fit', () {
      expect(infer('Modus ponens', ['p -> q', 'q']), isEmpty);
      expect(infer('Modus tollens', ['p -> q', '~p']), isEmpty);
      expect(infer('Disjunctive syllogism', ['p || q', 'p']), isEmpty);
      // Conjunction only builds formulas it was asked for.
      expect(infer('Conjunction', ['p', 'q']), isEmpty);
    });
  });

  group('rules of replacement', () {
    test('each gives the textbook equivalents', () {
      expect(replace('Double negation', '~~p'), contains(e('p')));
      expect(replace("De Morgan's laws", '~(p || q)'), {e('~p & ~q')});
      expect(replace("De Morgan's laws", '~p || ~q'), {e('~(p & q)')});
      expect(replace('Commutation', 'p & q'), {e('q & p')});
      expect(replace('Association', '(p || q) || r'), {e('p || (q || r)')});
      expect(
        replace('Distribution', 'p & (q || r)'),
        contains(e('(p & q) || (p & r)')),
      );
      expect(replace('Transposition', 'p -> q'), {e('~q -> ~p')});
      expect(replace('Material implication', 'p -> q'), {e('~p || q')});
      expect(
        replace('Material equivalence', 'p <-> q'),
        contains(e('(p -> q) & (q -> p)')),
      );
      expect(replace('Exportation', '(p & q) -> r'), {e('p -> (q -> r)')});
      expect(replace('Tautology', 'p || p'), {e('p')});
      expect(replace('Definition of XOR', 'p xor q'), {
        e('~(p <-> q)'),
        e('(p || q) & ~(p & q)'),
      });
      expect(
        replace('Definition of XOR', '(p || q) & ~(p & q)'),
        contains(e('p xor q')),
      );
      expect(replace('Definition of NAND', 'p nand q'), {e('~(p & q)')});
      expect(replace('Identity laws', 'p & T'), {e('p')});
      expect(replace('Domination laws', 'p || T'), {e('T')});
      expect(replace('Negation laws', 'p & ~p'), {e('F')});
    });

    test('they apply inside a line, not just to the whole line', () {
      expect(replace("De Morgan's laws", 'r -> ~(p || q)'), {
        e('r -> ~p & ~q'),
      });
    });

    test('adding ¬¬ is limited to the top of a line', () {
      final added = replace('Double negation', 'p & (q || r)');
      expect(added, contains(e('~~(p & (q || r))')));
      expect(added, contains(e('~~p & (q || r)')));
      expect(added, isNot(contains(e('p & (~~q || r)'))));
    });
  });

  // The Rules list shows these forms, so each must be a correct law.
  test('every written form parses and is sound', () {
    for (final rule in inferenceRules) {
      final [before, after] = rule.form.split('∴');
      final premises = [for (final p in before.split(',')) e(p)];
      expect(entails(premises, e(after)), isTrue, reason: rule.name);
    }
    for (final rule in replacementRules) {
      expect(rule.forms, isNotEmpty, reason: rule.name);
      for (final form in rule.forms) {
        final [left, right] = form.split('≡');
        expect(
          entails([e(left)], e(right)) && entails([e(right)], e(left)),
          isTrue,
          reason: '${rule.name}: $form',
        );
      }
    }
  });

  // The real safety net: on many random formulas, every line a rule
  // produces must follow from its inputs according to the truth table.
  test('every rule is sound on random formulas', () {
    final random = Random(42);
    for (var i = 0; i < 400; i++) {
      final a = randomFormula(random, 3);
      final b = randomFormula(random, 3);
      final targets = {
        randomFormula(random, 2),
        Binary(BinaryOperator.and, a, b),
      };

      for (final rule in replacementRules) {
        for (final result in rule.applyAnywhere(a)) {
          expect(
            entails([a], result) && entails([result], a),
            isTrue,
            reason: '${rule.name}: $a vs $result',
          );
        }
      }
      for (final rule in inferenceRules) {
        final inputs = rule.arity == 1 ? [a] : [a, b];
        for (final result in rule.derive(inputs, targets: targets)) {
          expect(
            entails(inputs, result),
            isTrue,
            reason: '${rule.name}: $inputs ∴ $result',
          );
        }
      }
    }
  });

  // Random pairs rarely fit a two-line rule, so also try pairs built to fit.
  test('two-line rules are sound on lines built to match', () {
    final random = Random(7);
    for (var i = 0; i < 200; i++) {
      final p = randomFormula(random, 2);
      final q = randomFormula(random, 2);
      final r = randomFormula(random, 2);
      Expression imp(Expression a, Expression b) =>
          Binary(BinaryOperator.implies, a, b);
      Expression or(Expression a, Expression b) =>
          Binary(BinaryOperator.or, a, b);
      final cases = <List<Expression>>[
        [imp(p, q), p],
        [imp(p, q), Not(q)],
        [imp(p, q), imp(q, r)],
        [or(p, q), Not(p)],
        [or(p, q), or(Not(p), r)],
        [Binary(BinaryOperator.and, imp(p, q), imp(r, p)), or(p, r)],
      ];
      for (final lines in cases) {
        for (final rule in inferenceRules.where((r) => r.arity == 2)) {
          for (final result in rule.derive(lines, targets: {p, q, r})) {
            expect(entails(lines, result), isTrue, reason: rule.name);
          }
        }
      }
    }
  });
}
