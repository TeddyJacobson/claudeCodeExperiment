/// The laws of logic a proof may use: the standard rules of inference and
/// rules of replacement (logical equivalences) taught in discrete math.
///
/// Each rule is pure: given lines, it lists what may be written next. The
/// proof search uses these to build proofs, and the tests check every rule
/// against truth tables.
library;

import 'expression.dart';

/// A rule of inference: from one or two earlier lines, write a new line.
///
/// Unlike replacement, these apply only to whole lines.
final class InferenceRule {
  const InferenceRule(this.name, this.form, this.arity, this._derive);

  /// Shown in a proof's justification column.
  final String name;

  /// The rule written out, e.g. "p → q,  p  ∴  q" (for the Rules list).
  final String form;

  /// How many earlier lines the rule uses (1 or 2), in order.
  final int arity;

  final Iterable<Expression> Function(
    List<Expression> lines,
    Set<Expression> targets,
  )
  _derive;

  /// Every line the rule allows from [lines] (exactly [arity] of them).
  ///
  /// Addition and Conjunction could build endless new formulas, so they
  /// only build formulas in [targets]. Other rules ignore it.
  Iterable<Expression> derive(
    List<Expression> lines, {
    Set<Expression> targets = const {},
  }) {
    assert(lines.length == arity);
    return _derive(lines, targets);
  }
}

/// A rule of replacement: swap a part of a line for an equivalent one.
///
/// These apply to any part of a line, not only the whole line.
final class ReplacementRule {
  const ReplacementRule(this.name, this.forms, this._rewrite, {this.maxDepth});

  /// Shown in a proof's justification column.
  final String name;

  /// The equivalences written out, e.g. ["¬¬p ≡ p"] (for the Rules list).
  final List<String> forms;

  /// Equivalents of one (sub)formula, matched at its top.
  final Iterable<Expression> Function(Expression part) _rewrite;

  /// How deep inside a line the rule may apply: 0 is the whole line only,
  /// null is anywhere. Used to stop rules that only add symbols (such as
  /// p into ¬¬p) from rewriting every part of every line.
  final int? maxDepth;

  /// Every line made by replacing one part of [line] using this rule.
  Iterable<Expression> applyAnywhere(Expression line) => _anywhere(line, 0);

  Iterable<Expression> _anywhere(Expression part, int depth) sync* {
    yield* _rewrite(part);
    if (maxDepth != null && depth >= maxDepth!) return;
    switch (part) {
      case Not(:final operand):
        for (final r in _anywhere(operand, depth + 1)) {
          yield Not(r);
        }
      case Binary(:final operator, :final left, :final right):
        for (final r in _anywhere(left, depth + 1)) {
          yield Binary(operator, r, right);
        }
        for (final r in _anywhere(right, depth + 1)) {
          yield Binary(operator, left, r);
        }
      case Variable() || Constant():
        break;
    }
  }
}

/// The justification for a line given as an assumption.
const premiseName = 'Premise';

// Shorthand constructors and patterns.
Expression _not(Expression a) => Not(a);
Expression _and(Expression a, Expression b) => Binary(BinaryOperator.and, a, b);
Expression _or(Expression a, Expression b) => Binary(BinaryOperator.or, a, b);
Expression _imp(Expression a, Expression b) =>
    Binary(BinaryOperator.implies, a, b);
Expression _iff(Expression a, Expression b) => Binary(BinaryOperator.iff, a, b);

const _andOp = BinaryOperator.and;
const _orOp = BinaryOperator.or;
const _impOp = BinaryOperator.implies;
const _iffOp = BinaryOperator.iff;

// ---------------------------------------------------------------------------
// Rules of inference
// ---------------------------------------------------------------------------

/// The rules of inference, in the order a textbook usually lists them.
const inferenceRules = [
  InferenceRule('Modus ponens', 'p → q,  p  ∴  q', 2, _modusPonens),
  InferenceRule('Modus tollens', 'p → q,  ¬q  ∴  ¬p', 2, _modusTollens),
  InferenceRule(
    'Hypothetical syllogism',
    'p → q,  q → r  ∴  p → r',
    2,
    _hypotheticalSyllogism,
  ),
  InferenceRule(
    'Disjunctive syllogism',
    'p ∨ q,  ¬p  ∴  q',
    2,
    _disjunctiveSyllogism,
  ),
  InferenceRule(
    'Constructive dilemma',
    '(p → q) ∧ (r → s),  p ∨ r  ∴  q ∨ s',
    2,
    _constructiveDilemma,
  ),
  InferenceRule('Resolution', 'p ∨ q,  ¬p ∨ r  ∴  q ∨ r', 2, _resolution),
  InferenceRule('Simplification', 'p ∧ q  ∴  p', 1, _simplification),
  InferenceRule('Conjunction', 'p,  q  ∴  p ∧ q', 2, _conjunction),
  InferenceRule('Addition', 'p  ∴  p ∨ q', 1, _addition),
];

/// p → q, p ∴ q
Iterable<Expression> _modusPonens(List<Expression> l, Set<Expression> _) sync* {
  if (l[0] case Binary(operator: _impOp, :final left, :final right)
      when left == l[1]) {
    yield right;
  }
}

/// p → q, ¬q ∴ ¬p
Iterable<Expression> _modusTollens(
  List<Expression> l,
  Set<Expression> _,
) sync* {
  if (l[0] case Binary(operator: _impOp, :final left, :final right)
      when l[1] == _not(right)) {
    yield _not(left);
  }
}

/// p → q, q → r ∴ p → r
Iterable<Expression> _hypotheticalSyllogism(
  List<Expression> l,
  Set<Expression> _,
) sync* {
  if ((l[0], l[1])
      case (
        Binary(operator: _impOp, left: final p, right: final q1),
        Binary(operator: _impOp, left: final q2, right: final r),
      )
      when q1 == q2) {
    yield _imp(p, r);
  }
}

/// p ∨ q, ¬p ∴ q   (and p ∨ q, ¬q ∴ p)
Iterable<Expression> _disjunctiveSyllogism(
  List<Expression> l,
  Set<Expression> _,
) sync* {
  if (l[0] case Binary(operator: _orOp, :final left, :final right)) {
    if (l[1] == _not(left)) yield right;
    if (l[1] == _not(right)) yield left;
  }
}

/// (p → q) ∧ (r → s), p ∨ r ∴ q ∨ s
Iterable<Expression> _constructiveDilemma(
  List<Expression> l,
  Set<Expression> _,
) sync* {
  if (l[0]
      case Binary(
        operator: _andOp,
        left: Binary(operator: _impOp, left: final p, right: final q),
        right: Binary(operator: _impOp, left: final r, right: final s),
      )
      when l[1] == _or(p, r)) {
    yield _or(q, s);
  }
}

/// p ∨ q, ¬p ∨ r ∴ q ∨ r
Iterable<Expression> _resolution(List<Expression> l, Set<Expression> _) sync* {
  if ((l[0], l[1])
      case (
        Binary(operator: _orOp, left: final p, right: final q),
        Binary(operator: _orOp, left: Not(operand: final notP), right: final r),
      )
      when p == notP) {
    yield _or(q, r);
  }
}

/// p ∧ q ∴ p   (and ∴ q)
Iterable<Expression> _simplification(
  List<Expression> l,
  Set<Expression> _,
) sync* {
  if (l[0] case Binary(operator: _andOp, :final left, :final right)) {
    yield left;
    yield right;
  }
}

/// p, q ∴ p ∧ q   (only when p ∧ q is one of [targets])
Iterable<Expression> _conjunction(
  List<Expression> l,
  Set<Expression> targets,
) sync* {
  final result = _and(l[0], l[1]);
  if (targets.contains(result)) yield result;
}

/// p ∴ p ∨ q   (only when p ∨ q is one of [targets])
Iterable<Expression> _addition(
  List<Expression> l,
  Set<Expression> targets,
) sync* {
  for (final target in targets) {
    if (target case Binary(operator: _orOp, :final left) when left == l[0]) {
      yield target;
    }
  }
}

// ---------------------------------------------------------------------------
// Rules of replacement
// ---------------------------------------------------------------------------

/// The rules of replacement. Each lists equivalents in both directions,
/// except where a direction only adds clutter (noted on the rule).
const replacementRules = [
  ReplacementRule('Double negation', ['¬¬p ≡ p'], _doubleNegationRemove),
  // Adding ¬¬ is only allowed near the top of a line; anywhere would
  // flood the search with useless lines.
  ReplacementRule(
    'Double negation',
    ['¬¬p ≡ p'],
    _doubleNegationAdd,
    maxDepth: 1,
  ),
  ReplacementRule("De Morgan's laws", [
    '¬(p ∧ q) ≡ ¬p ∨ ¬q',
    '¬(p ∨ q) ≡ ¬p ∧ ¬q',
  ], _deMorgan),
  ReplacementRule('Commutation', [
    'p ∧ q ≡ q ∧ p',
    'p ∨ q ≡ q ∨ p',
  ], _commutation),
  ReplacementRule('Association', [
    '(p ∧ q) ∧ r ≡ p ∧ (q ∧ r)',
    '(p ∨ q) ∨ r ≡ p ∨ (q ∨ r)',
  ], _association),
  ReplacementRule('Distribution', [
    'p ∧ (q ∨ r) ≡ (p ∧ q) ∨ (p ∧ r)',
    'p ∨ (q ∧ r) ≡ (p ∨ q) ∧ (p ∨ r)',
  ], _distribution),
  ReplacementRule('Transposition', ['p → q ≡ ¬q → ¬p'], _transposition),
  ReplacementRule('Material implication', [
    'p → q ≡ ¬p ∨ q',
  ], _materialImplication),
  ReplacementRule('Material equivalence', [
    'p ↔ q ≡ (p → q) ∧ (q → p)',
    'p ↔ q ≡ (p ∧ q) ∨ (¬p ∧ ¬q)',
  ], _materialEquivalence),
  ReplacementRule('Exportation', ['(p ∧ q) → r ≡ p → (q → r)'], _exportation),
  // Only p ∧ p into p (and ∨): the other way, p ∧ p comes from
  // Conjunction and p ∨ p from Addition when a proof needs them.
  ReplacementRule('Tautology', ['p ∧ p ≡ p', 'p ∨ p ≡ p'], _tautologyRemove),
  ReplacementRule('Definition of XOR', [
    'p ⊕ q ≡ (p ∨ q) ∧ ¬(p ∧ q)',
    'p ⊕ q ≡ ¬(p ↔ q)',
  ], _xorDefinition),
  ReplacementRule('Definition of NAND', ['p ↑ q ≡ ¬(p ∧ q)'], _nandDefinition),
  // The constant laws only simplify (towards fewer symbols).
  ReplacementRule('Identity laws', ['p ∧ T ≡ p', 'p ∨ F ≡ p'], _identity),
  ReplacementRule('Domination laws', ['p ∨ T ≡ T', 'p ∧ F ≡ F'], _domination),
  ReplacementRule('Negation laws', [
    'p ∨ ¬p ≡ T',
    'p ∧ ¬p ≡ F',
    '¬T ≡ F',
    '¬F ≡ T',
  ], _negation),
];

/// ¬¬p ≡ p
Iterable<Expression> _doubleNegationRemove(Expression e) sync* {
  if (e case Not(operand: Not(:final operand))) yield operand;
}

Iterable<Expression> _doubleNegationAdd(Expression e) sync* {
  yield _not(_not(e));
}

/// ¬(p ∧ q) ≡ ¬p ∨ ¬q,  ¬(p ∨ q) ≡ ¬p ∧ ¬q
Iterable<Expression> _deMorgan(Expression e) sync* {
  switch (e) {
    case Not(operand: Binary(operator: _andOp, :final left, :final right)):
      yield _or(_not(left), _not(right));
    case Not(operand: Binary(operator: _orOp, :final left, :final right)):
      yield _and(_not(left), _not(right));
    case Binary(
      operator: _orOp,
      left: Not(operand: final p),
      right: Not(operand: final q),
    ):
      yield _not(_and(p, q));
    case Binary(
      operator: _andOp,
      left: Not(operand: final p),
      right: Not(operand: final q),
    ):
      yield _not(_or(p, q));
    default:
      break;
  }
}

/// p ∧ q ≡ q ∧ p,  p ∨ q ≡ q ∨ p
Iterable<Expression> _commutation(Expression e) sync* {
  if (e case Binary(:final operator, :final left, :final right)
      when operator == _andOp || operator == _orOp) {
    yield Binary(operator, right, left);
  }
}

/// (p ∧ q) ∧ r ≡ p ∧ (q ∧ r), and the same for ∨
Iterable<Expression> _association(Expression e) sync* {
  if (e case Binary(:final operator, :final left, :final right)
      when operator == _andOp || operator == _orOp) {
    if (left case Binary(operator: final inner, left: final p, right: final q)
        when inner == operator) {
      yield Binary(operator, p, Binary(operator, q, right));
    }
    if (right case Binary(operator: final inner, left: final q, right: final r)
        when inner == operator) {
      yield Binary(operator, Binary(operator, left, q), r);
    }
  }
}

/// p ∧ (q ∨ r) ≡ (p ∧ q) ∨ (p ∧ r),  p ∨ (q ∧ r) ≡ (p ∨ q) ∧ (p ∨ r)
Iterable<Expression> _distribution(Expression e) sync* {
  for (final (outer, inner) in [(_andOp, _orOp), (_orOp, _andOp)]) {
    // Spread out: p outer (q inner r)
    if (e
        case Binary(
          operator: final o,
          left: final p,
          right: Binary(operator: final i, left: final q, right: final r),
        )
        when o == outer && i == inner) {
      yield Binary(inner, Binary(outer, p, q), Binary(outer, p, r));
    }
    // Gather back: (p outer q) inner (p outer r)
    if (e
        case Binary(
          operator: final i,
          left: Binary(operator: final o1, left: final p1, right: final q),
          right: Binary(operator: final o2, left: final p2, right: final r),
        )
        when i == inner && o1 == outer && o2 == outer && p1 == p2) {
      yield Binary(outer, p1, Binary(inner, q, r));
    }
  }
}

/// p → q ≡ ¬q → ¬p
Iterable<Expression> _transposition(Expression e) sync* {
  if (e case Binary(operator: _impOp, :final left, :final right)) {
    yield _imp(_not(right), _not(left));
    if ((left, right) case (Not(operand: final q), Not(operand: final p))) {
      yield _imp(p, q);
    }
  }
}

/// p → q ≡ ¬p ∨ q
Iterable<Expression> _materialImplication(Expression e) sync* {
  switch (e) {
    case Binary(operator: _impOp, :final left, :final right):
      yield _or(_not(left), right);
    case Binary(operator: _orOp, left: Not(operand: final p), right: final q):
      yield _imp(p, q);
    default:
      break;
  }
}

/// p ↔ q ≡ (p → q) ∧ (q → p),  p ↔ q ≡ (p ∧ q) ∨ (¬p ∧ ¬q)
Iterable<Expression> _materialEquivalence(Expression e) sync* {
  switch (e) {
    case Binary(operator: _iffOp, left: final p, right: final q):
      yield _and(_imp(p, q), _imp(q, p));
      yield _or(_and(p, q), _and(_not(p), _not(q)));
    case Binary(
          operator: _andOp,
          left: Binary(operator: _impOp, left: final p1, right: final q1),
          right: Binary(operator: _impOp, left: final q2, right: final p2),
        )
        when p1 == p2 && q1 == q2:
      yield _iff(p1, q1);
    case Binary(
          operator: _orOp,
          left: Binary(operator: _andOp, left: final p1, right: final q1),
          right: Binary(
            operator: _andOp,
            left: Not(operand: final p2),
            right: Not(operand: final q2),
          ),
        )
        when p1 == p2 && q1 == q2:
      yield _iff(p1, q1);
    default:
      break;
  }
}

/// (p ∧ q) → r ≡ p → (q → r)
Iterable<Expression> _exportation(Expression e) sync* {
  switch (e) {
    case Binary(
      operator: _impOp,
      left: Binary(operator: _andOp, left: final p, right: final q),
      right: final r,
    ):
      yield _imp(p, _imp(q, r));
    case Binary(
      operator: _impOp,
      left: final p,
      right: Binary(operator: _impOp, left: final q, right: final r),
    ):
      yield _imp(_and(p, q), r);
    default:
      break;
  }
}

/// p ∧ p ≡ p,  p ∨ p ≡ p
Iterable<Expression> _tautologyRemove(Expression e) sync* {
  if (e case Binary(:final operator, :final left, :final right)
      when (operator == _andOp || operator == _orOp) && left == right) {
    yield left;
  }
}

/// p ⊕ q ≡ (p ∨ q) ∧ ¬(p ∧ q),  p ⊕ q ≡ ¬(p ↔ q)
Iterable<Expression> _xorDefinition(Expression e) sync* {
  switch (e) {
    case Binary(operator: BinaryOperator.xor, :final left, :final right):
      yield _and(_or(left, right), _not(_and(left, right)));
      yield _not(_iff(left, right));
    case Not(operand: Binary(operator: _iffOp, :final left, :final right)):
      yield Binary(BinaryOperator.xor, left, right);
    case Binary(
          operator: _andOp,
          left: Binary(operator: _orOp, left: final p1, right: final q1),
          right: Not(
            operand: Binary(operator: _andOp, left: final p2, right: final q2),
          ),
        )
        when p1 == p2 && q1 == q2:
      yield Binary(BinaryOperator.xor, p1, q1);
    default:
      break;
  }
}

/// p ↑ q ≡ ¬(p ∧ q)
Iterable<Expression> _nandDefinition(Expression e) sync* {
  switch (e) {
    case Binary(operator: BinaryOperator.nand, :final left, :final right):
      yield _not(_and(left, right));
    case Not(operand: Binary(operator: _andOp, :final left, :final right)):
      yield Binary(BinaryOperator.nand, left, right);
    default:
      break;
  }
}

/// p ∧ T ≡ p,  p ∨ F ≡ p   (either side)
Iterable<Expression> _identity(Expression e) sync* {
  if (e case Binary(:final operator, :final left, :final right)) {
    final identity = switch (operator) {
      _andOp => const Constant(true),
      _orOp => const Constant(false),
      _ => null,
    };
    if (identity == null) return;
    if (right == identity) yield left;
    if (left == identity) yield right;
  }
}

/// p ∨ T ≡ T,  p ∧ F ≡ F   (either side)
Iterable<Expression> _domination(Expression e) sync* {
  if (e case Binary(:final operator, :final left, :final right)) {
    final dominator = switch (operator) {
      _andOp => const Constant(false),
      _orOp => const Constant(true),
      _ => null,
    };
    if (dominator != null && (left == dominator || right == dominator)) {
      yield dominator;
    }
  }
}

/// p ∨ ¬p ≡ T,  p ∧ ¬p ≡ F,  ¬T ≡ F,  ¬F ≡ T
Iterable<Expression> _negation(Expression e) sync* {
  switch (e) {
    case Not(operand: Constant(:final value)):
      yield Constant(!value);
    case Binary(:final operator, :final left, :final right)
        when (operator == _andOp || operator == _orOp) &&
            (left == _not(right) || right == _not(left)):
      yield Constant(operator == _orOp);
    default:
      break;
  }
}
