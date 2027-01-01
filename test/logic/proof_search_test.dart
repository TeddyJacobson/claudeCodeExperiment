import 'dart:convert';

import 'package:discrete_math_solver/logic/expression.dart';
import 'package:discrete_math_solver/logic/parser.dart';
import 'package:discrete_math_solver/logic/proof.dart';
import 'package:discrete_math_solver/logic/proof_search.dart';
import 'package:discrete_math_solver/logic/validity.dart';
import 'package:flutter_test/flutter_test.dart';

Expression e(String text) => parseProposition(text);

/// Finds a proof, checks it line by line, and checks that storing it as JSON
/// loses nothing.
Proof prove(List<String> premises, String conclusion) {
  final ps = [for (final p in premises) e(p)];
  final proof = findProof(ps, e(conclusion));
  expect(proof, isNotNull, reason: '$premises ∴ $conclusion');
  expect(checkProof(proof!, ps, e(conclusion)), isTrue);
  expect(proof.steps.last.line, e(conclusion));
  final stored = Proof.fromJson(jsonDecode(jsonEncode(proof)) as List);
  expect('$stored', '$proof');
  expect(checkProof(stored, ps, e(conclusion)), isTrue);
  return proof;
}

void main() {
  test('one-step proofs cite the right rule and lines', () {
    final proof = prove(['p -> q', 'p'], 'q');
    expect(proof.steps.map((s) => s.justification), [
      'Premise',
      'Premise',
      '1, 2, Modus ponens',
    ]);

    final deMorgan = prove(['~(p || q)'], '~p & ~q');
    expect(deMorgan.steps.last.justification, "1, De Morgan's laws");
  });

  test('textbook arguments are proved', () {
    prove(['p -> q', 'q -> r', 'p'], 'r');
    prove(['p -> q', '~q'], '~p');
    prove(['p || q', '~p'], 'q');
    prove(['p & q'], 'q & p');
    prove(['p -> q', 'r -> s', 'p || r'], 'q || s');
    prove(['(p & q) -> r', 'p', 'q'], 'r');
    prove(['p <-> q', 'p'], 'q');
    prove(['p <-> q', 'q <-> r'], 'p <-> r'); // needs Conjunction of a non-part
    prove(['~(p & q)', 'p'], '~q');
    prove(['p -> q', '~p -> r', '~q'], 'r');
    prove(['p || (q & r)'], 'p || q');
    // Rosen: "It is not sunny and colder than yesterday..." example.
    prove(['~p & q', 'r -> p', '~r -> s', 's -> t'], 't');
  });

  test('every connective can be used and concluded', () {
    // Everything that follows from p ∘ q and one side's truth value, or that
    // both sides' truth values say about p ∘ q.
    const literals = ['p', '~p', 'q', '~q'];
    var proved = 0;
    for (final op in ['&', '||', 'xor', 'nand', '->', '<->']) {
      for (final (premises, conclusion) in [
        for (final whole in ['p $op q', '~(p $op q)'])
          for (final given in literals)
            for (final goal in literals) ([whole, given], goal),
        for (final p in ['p', '~p'])
          for (final q in ['q', '~q'])
            for (final goal in ['p $op q', '~(p $op q)']) ([p, q], goal),
      ]) {
        final ps = [for (final p in premises) e(p)];
        if (checkValidity(ps, e(conclusion)) is! Valid) continue;
        prove(premises, conclusion);
        proved++;
      }
    }
    expect(proved, greaterThan(80));
  });

  test('XOR proofs beyond the basics', () {
    prove(['p xor q'], 'q xor p');
    prove(['p xor q'], 'p || q');
    prove(['p xor q', 'q -> r', '~p'], 'r');
    prove(['p xor ~q'], '~(p xor q)');
  });

  test('proofs with lines longer than a user may type can be stored', () {
    final long = [for (var i = 0; i < 22; i++) 'variable$i'].join('&');
    final proof = prove(['~~($long)'], long);
    expect(proof.steps.first.line.toString().length, greaterThan(250));
  });

  test('a conclusion that is already a premise needs no steps', () {
    final proof = prove(['p', 'q'], 'q');
    expect(proof.steps, hasLength(2));
  });

  test('inconsistent premises prove anything', () {
    prove(['p', '~p'], 'q');
  });

  test('gives up (null) rather than running forever', () {
    // Invalid, so no proof exists; the search must still stop.
    expect(findProof([e('p -> q'), e('q')], e('p'), limit: 500), isNull);
    expect(findProof([], e('p || ~p')), isNull);
  });

  test('short formulas do not crowd out a long premise', () {
    // Scoring every formula by its steps plus its full size fails here: the
    // pieces of the long premise wait behind thousands of short formulas.
    final long = [
      for (var i = 0; i < 17; i++) '(${'pqrst'[i % 5]} -> ${'qrstp'[i % 5]})',
    ].join(' & ');
    prove([long], 't -> q');
  });

  test('a short formula is tried early even if it took more steps', () {
    // Going strictly by step count, or level by level, fails here.
    prove(['~~p', 'q -> p'], '(r & p) || ~r');
  });

  test('says why it gave up', () {
    final premises = [e('p xor q'), e('q xor r')];
    NoProofReason? reason(List<Expression> premises, {Duration? maxTime}) =>
        searchForProof(
          premises,
          e('s'),
          limit: 50,
          maxTime: maxTime ?? maxSearchTime,
        ).reason;
    expect(reason([]), NoProofReason.noPremises);
    expect(reason(premises), NoProofReason.limit);
    expect(reason(premises, maxTime: Duration.zero), NoProofReason.time);
    expect(searchForProof([e('p')], e('p')).reason, isNull);
    // From p alone there is little to build, and never q.
    final small = searchForProof([e('p')], e('q'), limit: 100000);
    expect(small.reason, NoProofReason.exhausted);
  });

  test('the checker allows any citing order and reversed equivalences', () {
    final premises = [e('p -> q'), e('p')];
    final proof = Proof([
      ProofStep(premises[0], 'Premise'),
      ProofStep(premises[1], 'Premise'),
      ProofStep(e('q'), 'Modus ponens', const [2, 1]),
      ProofStep(e('q & q'), 'Tautology', const [3]),
    ]);
    expect(checkProof(proof, premises, e('q & q')), isTrue);
  });

  test('the checker rejects broken proofs', () {
    final premises = [e('p -> q'), e('p')];
    final good = findProof(premises, e('q'))!;
    expect(checkProof(good, premises, e('q')), isTrue);

    // Wrong rule name.
    final wrongRule = Proof([
      ...good.steps.take(2),
      ProofStep(e('q'), 'Modus tollens', const [1, 2]),
    ]);
    expect(checkProof(wrongRule, premises, e('q')), isFalse);

    // A "premise" that was never given.
    final madeUp = Proof([ProofStep(e('q'), 'Premise')]);
    expect(checkProof(madeUp, premises, e('q')), isFalse);

    // Citing a later line.
    final forward = Proof([
      ProofStep(e('q'), 'Modus ponens', const [2, 3]),
      ...good.steps.take(2),
    ]);
    expect(checkProof(forward, premises, e('q')), isFalse);
  });

  // The end of each of these proofs comes from the backward search; without
  // it, they took more than the default limit.
  for (final (premises, conclusion) in [
    (['p xor ~q', 'p'], '~(p xor q)'),
    (['p xor ~q', 'q xor r'], 'p xor r'),
    (['(p nand q) nand r', '~q'], 'p nand r'),
    (['p -> r', 'q -> r'], '(p or q) -> r'),
    (['(p or q) -> r', 'q or r'], 'p or r'),
  ]) {
    test('searching from both ends proves ${premises.join(', ')} ∴ '
        '$conclusion', () {
      prove(premises, conclusion);
    });
  }

  // Trying formulas in order of proof length alone, these ran out of tries.
  for (final (premises, conclusion) in [
    (['p xor q xor r xor s', '~s', '~r'], 'p xor q'),
    (['(p or q) -> (r and s)', 'q or r'], 'p or r'),
    (['(p or q or s) -> r', 'q or r'], 'p or s or r'),
  ]) {
    test('trying short formulas first proves ${premises.join(', ')} ∴ '
        '$conclusion', () {
      prove(premises, conclusion);
    });
  }

  // Formulas this long once used gigabytes of memory, crashing the app
  // before the search had even begun.
  for (final symbol in ['⊕', '↔', '∨']) {
    test('the longest formulas of $symbol do not run away', () {
      final longest = [for (var i = 0; i < 125; i++) 'pqrst'[i % 5]]
          .join(symbol);
      final clock = Stopwatch()..start();
      findProof(
        [parseProposition(longest)],
        parseProposition('p & ~p'),
        limit: 20,
      );
      expect(clock.elapsed, lessThan(const Duration(seconds: 20)));
    });
  }
}
