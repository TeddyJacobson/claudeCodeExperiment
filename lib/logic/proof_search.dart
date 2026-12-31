/// Finds a step-by-step proof that a conclusion follows from premises,
/// using the laws in `rules.dart`.
///
/// This is planning with the hMax heuristic. Each formula is a fact, each
/// rule applied to particular lines is an action, the premises are the
/// start state and the conclusion is the goal. A formula's hMax cost is the
/// fewest rule applications stacked on top of each other needed to reach
/// it (1 + the largest cost of the lines it uses; premises cost 0).
///
/// Proofs never lose a line, so planning has no "delete effects" here.
/// That means the hMax computation itself (a generalised Dijkstra that
/// settles formulas in order of cost) also finds a real proof: each
/// formula remembers the rule and lines that first reached it at its
/// cheapest cost. Ties are broken by hAdd (roughly, how many lines the
/// formula's proof needs), which keeps proofs short.
///
/// Without limits there would be endless new formulas (p, p ∨ q,
/// (p ∨ q) ∨ q...), so the search only keeps formulas no bigger than
/// twice the largest premise or conclusion, lets Addition and Conjunction
/// build only pieces of the argument (or formulas a replacement or two
/// away from one), and gives up after
/// its limit.
library;

import 'dart:math';

import 'expression.dart';
import 'parser.dart';
import 'rules.dart';

/// One line of a proof.
class ProofStep {
  const ProofStep(this.line, this.rule, [this.from = const []]);

  final Expression line;

  /// The rule that justifies the line, or [premiseName].
  final String rule;

  /// 1-based numbers of the earlier lines the rule was applied to.
  final List<int> from;

  /// "1, 2, Modus ponens", or "Premise".
  String get justification => [...from, rule].join(', ');

  /// Longest stored line read back. The search lets lines grow to about
  /// twice the largest formula typed, plus the spaces and parentheses added
  /// in printing; this is well above that.
  static const _maxLineLength = 10000;

  Map<String, Object> toJson() => {
    'line': line.toString(),
    'rule': rule,
    'from': from,
  };

  /// Reads a step written by [toJson]; throws if it is not in that shape.
  factory ProofStep.fromJson(Map<String, dynamic> json) => ProofStep(
    parseProposition(json['line'] as String, maxLength: _maxLineLength),
    json['rule'] as String,
    [for (final n in json['from'] as List) n as int],
  );
}

/// A proof: the premises first, each later line justified by earlier ones,
/// ending with the conclusion.
class Proof {
  const Proof(this.steps, {this.byClaude = false});

  final List<ProofStep> steps;

  /// Written by Claude, so its steps may be wrong, unlike [findProof]'s.
  final bool byClaude;

  /// The stored form of the steps.
  List<Object> toJson() => [for (final step in steps) step.toJson()];

  /// Reads a proof written by [toJson]; throws if it is not in that shape.
  /// It may still be wrong, so use [checkProof] before trusting it.
  factory Proof.fromJson(List<dynamic> json, {bool byClaude = false}) => Proof([
    for (final step in json) ProofStep.fromJson(step as Map<String, dynamic>),
  ], byClaude: byClaude);

  /// One numbered step per line: "3. q [1, 2, Modus ponens]".
  @override
  String toString() => [
    for (final (i, step) in steps.indexed)
      '${i + 1}. ${step.line} [${step.justification}]',
  ].join('\n');
}

/// How many different formulas [findProof] reaches before giving up, unless
/// told otherwise.
const defaultSearchLimit = 5000;

/// [findProof] also gives up after this long, whatever its limit: a few very
/// long arguments would otherwise take many minutes.
const maxSearchTime = Duration(minutes: 1);

/// Searches for a proof of [conclusion] from [premises]; null if none was
/// found within [limit] formulas. A higher limit can find more proofs, but
/// takes longer to give up.
///
/// Only call this for valid arguments (see `validity.dart`): for invalid
/// ones it always searches until the limit.
Proof? findProof(
  List<Expression> premises,
  Expression conclusion, {
  int limit = defaultSearchLimit,
}) {
  if (premises.isEmpty) return null; // nothing to start from
  return _ProofSearch(premises, conclusion, limit).run();
}

/// How a formula was first reached at its cheapest cost.
class _Derivation {
  const _Derivation(this.rule, this.from, this.hMax, this.hAdd);

  final String rule;
  final List<Expression> from;

  /// See the library comment.
  final int hMax;
  final int hAdd;
}

class _ProofSearch {
  _ProofSearch(this.premises, this.conclusion, this.limit) {
    var largest = 0;
    for (final formula in [...premises, conclusion]) {
      if (formula.size > largest) largest = formula.size;
    }
    _sizeLimit = 2 * largest + 1;
    // ⊕ and ↔ are short but what they stand for is not, and a proof needs
    // room to write one out at a time.
    for (final formula in [...premises, conclusion]) {
      final size = formula.size + _writingOutAdds(formula);
      if (size > _sizeLimit) _sizeLimit = size;
    }

    final parts = <Expression>{};
    for (final formula in [...premises, conclusion]) {
      _collectParts(formula, parts);
    }
    // p ⊕ q and p ↔ q are each other's negation, so a proof about either may
    // need to build both: p ⊕ q from (p ∨ q) ∧ ¬(p ∧ q), and p ↔ q from both
    // sides being true, p ∧ q, or both false, ¬p ∧ ¬q.
    for (final part in parts.toList()) {
      if (part case Binary(:final operator, :final left, :final right)
          when operator == BinaryOperator.xor ||
              operator == BinaryOperator.iff) {
        final both = Binary(BinaryOperator.and, left, right);
        parts.addAll([
          Binary(BinaryOperator.xor, left, right),
          Binary(BinaryOperator.or, left, right),
          Not(both),
          Binary(BinaryOperator.iff, left, right),
          both,
          Binary(BinaryOperator.and, Not(left), Not(right)),
        ]);
      }
    }
    _targets.addAll(parts);
    _addVariants(parts);
    // Any part ∨ the conclusion, for Addition: from contradictory premises
    // p and ¬p, a proof goes p ∨ C, then C by disjunctive syllogism.
    for (final part in parts) {
      _targets.add(Binary(BinaryOperator.or, part, conclusion));
    }
  }

  /// Adds to [_targets] what one or two replacements turn [parts] into, e.g.
  /// (p → r) ∧ (r → p) for p ↔ r, or q ∨ ¬p for p → q.
  ///
  /// Very long formulas have millions of these, so it stops when they take
  /// up too much memory or time; the search then makes do with those it has.
  void _addVariants(Set<Expression> parts) {
    var room = _maxTargetSize;
    var frontier = parts;
    for (var step = 0; step < 2; step++) {
      final variants = <Expression>{};
      for (final target in frontier) {
        for (final rule in replacementRules) {
          for (final result in rule.applyAnywhere(target)) {
            if (result.size > _sizeLimit || !_targets.add(result)) continue;
            variants.add(result);
            room -= result.size;
          }
        }
        if (room < 0 || _clock.elapsed > maxSearchTime) return;
      }
      frontier = variants;
    }
  }

  /// The most that all variants in [_targets] may add up to in size. Ordinary
  /// arguments stay far below this.
  static const _maxTargetSize = 2000000;

  final List<Expression> premises;
  final Expression conclusion;
  final int limit;

  /// What Addition and Conjunction may build (see the constructor).
  final _targets = <Expression>{};

  late int _sizeLimit;

  /// Settled formulas: their cheapest derivation is final.
  final _settled = <Expression, _Derivation>{};

  /// Best derivation found so far for each formula of the next cost level.
  var _next = <Expression, _Derivation>{};

  // Settled formulas indexed by shape, to find the partner lines a
  // two-line rule needs without trying every pair.
  final _implicationsByAntecedent = <Expression, List<Expression>>{};
  final _implicationsByConsequent = <Expression, List<Expression>>{};
  final _disjunctionsByLeft = <Expression, List<Expression>>{};
  final _disjunctionsByRight = <Expression, List<Expression>>{};

  /// (p → q) ∧ (r → s) lines, by the p ∨ r they need.
  final _dilemmasByDisjunction = <Expression, List<Expression>>{};

  /// Conjunction targets, by each of their two sides.
  final _conjunctionTargetsByPart = <Expression, List<Binary>>{};

  final _clock = Stopwatch()..start();

  bool get _outOfBudget =>
      _settled.length >= limit || _clock.elapsed > maxSearchTime;

  Proof? run() {
    for (final target in _targets) {
      if (target case Binary(operator: BinaryOperator.and, :final left)) {
        _conjunctionTargetsByPart.putIfAbsent(left, () => []).add(target);
        _conjunctionTargetsByPart
            .putIfAbsent(target.right, () => [])
            .add(target);
      }
    }

    // Cost 0: the premises.
    for (final premise in premises) {
      if (_settled.containsKey(premise)) continue;
      _settle(premise, const _Derivation(premiseName, [], 0, 0));
    }

    // Then each cost level in turn. Every formula offered while settling
    // level L costs exactly L + 1, so _next is complete before it is used.
    while (!_settled.containsKey(conclusion)) {
      // Reached: nothing later can reach it more cheaply, so stop here
      // rather than finishing the level.
      if (_next[conclusion] case final derivation?) {
        _settled[conclusion] = derivation;
        break;
      }
      if (_next.isEmpty || _outOfBudget) return null;
      final level = _byCost(_next);
      _next = {};
      for (final MapEntry(key: formula, value: derivation) in level) {
        if (_settled.containsKey(formula)) continue;
        _settle(formula, derivation);
        if (_next.containsKey(conclusion)) break;
        if (_outOfBudget) return null;
      }
    }
    return _extractProof();
  }

  void _settle(Expression formula, _Derivation derivation) {
    _settled[formula] = derivation;
    _index(formula);

    for (final rule in inferenceRules.where((r) => r.arity == 1)) {
      for (final result in rule.derive([formula], targets: _targets)) {
        _offer(result, rule.name, [formula]);
      }
    }
    for (final rule in replacementRules) {
      for (final result in rule.applyAnywhere(formula)) {
        _offer(result, rule.name, [formula]);
      }
    }
    for (final partner in _partners(formula)) {
      for (final rule in inferenceRules.where((r) => r.arity == 2)) {
        for (final lines in [
          [formula, partner],
          [partner, formula],
        ]) {
          for (final result in rule.derive(lines, targets: _targets)) {
            _offer(result, rule.name, lines);
          }
        }
      }
    }
  }

  /// Records a way to reach [formula] from settled [from] lines, if it is
  /// within the limits and beats what is known.
  void _offer(Expression formula, String rule, List<Expression> from) {
    if (_settled.containsKey(formula) || formula.size > _sizeLimit) return;
    var hMax = 0, hAdd = 1;
    for (final line in from) {
      final d = _settled[line]!;
      if (d.hMax > hMax) hMax = d.hMax;
      hAdd += d.hAdd;
    }
    final derivation = _Derivation(rule, from, hMax + 1, hAdd);
    final known = _next[formula];
    if (known == null || derivation.hAdd < known.hAdd) {
      _next[formula] = derivation;
      if (_next.length > 2 * limit) _pruneNext();
    }
  }

  /// Forgets the formulas of the next level that the limit would never let
  /// the search get to, to save memory. Loses no proofs: later offers can
  /// only push them further back, and a cheaper way to one offers it again.
  void _pruneNext() {
    final kept = _byCost(_next).take(limit - _settled.length + 1);
    _next = Map.fromEntries([
      ...kept,
      // Reached, so the search is about to end with it.
      if (_next[conclusion] case final derivation?)
        MapEntry(conclusion, derivation),
    ]);
  }

  static List<MapEntry<Expression, _Derivation>> _byCost(
    Map<Expression, _Derivation> level,
  ) =>
      level.entries.toList()
        ..sort((a, b) => a.value.hAdd.compareTo(b.value.hAdd));

  void _index(Expression f) {
    void add<K>(Map<K, List<Expression>> map, K key) =>
        map.putIfAbsent(key, () => []).add(f);
    switch (f) {
      case Binary(operator: BinaryOperator.implies, :final left, :final right):
        add(_implicationsByAntecedent, left);
        add(_implicationsByConsequent, right);
      case Binary(operator: BinaryOperator.or, :final left, :final right):
        add(_disjunctionsByLeft, left);
        add(_disjunctionsByRight, right);
      case Binary(
        operator: BinaryOperator.and,
        left: Binary(operator: BinaryOperator.implies, left: final p),
        right: Binary(operator: BinaryOperator.implies, left: final r),
      ):
        add(_dilemmasByDisjunction, Binary(BinaryOperator.or, p, r));
      default:
        break;
    }
  }

  /// Settled lines that may combine with [f] in some two-line rule.
  Set<Expression> _partners(Expression f) {
    final partners = <Expression>{};
    void lookUp(Expression key) {
      if (_settled.containsKey(key)) partners.add(key);
    }

    void addAll(List<Expression>? lines) => partners.addAll(lines ?? []);

    // f as the minor line: p for p → q, ¬q for p → q, ¬p for p ∨ q...
    addAll(_implicationsByAntecedent[f]);
    if (f case Not(:final operand)) {
      addAll(_implicationsByConsequent[operand]);
      addAll(_disjunctionsByLeft[operand]);
      addAll(_disjunctionsByRight[operand]);
    }
    addAll(_dilemmasByDisjunction[f]);
    for (final target in _conjunctionTargetsByPart[f] ?? <Binary>[]) {
      lookUp(target.left);
      lookUp(target.right);
    }

    // f as the major line.
    switch (f) {
      case Binary(operator: BinaryOperator.implies, :final left, :final right):
        lookUp(left);
        lookUp(Not(right));
        addAll(_implicationsByAntecedent[right]);
        addAll(_implicationsByConsequent[left]);
      case Binary(operator: BinaryOperator.or, :final left, :final right):
        lookUp(Not(left));
        lookUp(Not(right));
        // Resolution: p ∨ q with ¬p ∨ r, either way round.
        addAll(_disjunctionsByLeft[Not(left)]);
        if (left case Not(:final operand)) {
          addAll(_disjunctionsByLeft[operand]);
        }
      case Binary(
        operator: BinaryOperator.and,
        left: Binary(operator: BinaryOperator.implies, left: final p),
        right: Binary(operator: BinaryOperator.implies, left: final r),
      ):
        lookUp(Binary(BinaryOperator.or, p, r));
      default:
        break;
    }
    partners.remove(f);
    return partners;
  }

  /// Lists the premises, then every line the conclusion depends on, each
  /// after the lines it uses.
  Proof _extractProof() {
    final steps = <ProofStep>[];
    final numbers = <Expression, int>{};

    for (final premise in premises) {
      if (numbers.containsKey(premise)) continue;
      steps.add(ProofStep(premise, premiseName));
      numbers[premise] = steps.length;
    }

    void visit(Expression formula) {
      if (numbers.containsKey(formula)) return;
      final derivation = _settled[formula]!;
      derivation.from.forEach(visit);
      steps.add(
        ProofStep(formula, derivation.rule, [
          for (final line in derivation.from) numbers[line]!,
        ]),
      );
      numbers[formula] = steps.length;
    }

    visit(conclusion);
    return Proof(steps);
  }

  /// The most that [e] grows by writing out one of its p ↔ q as
  /// (p ∧ q) ∨ (¬p ∧ ¬q), or one p ⊕ q as the negation of that.
  static int _writingOutAdds(Expression e) => switch (e) {
    Variable() || Constant() => 0,
    Not(:final operand) => _writingOutAdds(operand),
    Binary(:final operator, :final left, :final right) => [
      _writingOutAdds(left),
      _writingOutAdds(right),
      if (operator == BinaryOperator.iff) 4 + left.size + right.size,
      if (operator == BinaryOperator.xor) 5 + left.size + right.size,
    ].reduce(max),
  };

  static void _collectParts(Expression e, Set<Expression> into) {
    into.add(e);
    switch (e) {
      case Not(:final operand):
        _collectParts(operand, into);
      case Binary(:final left, :final right):
        _collectParts(left, into);
        _collectParts(right, into);
      case Variable() || Constant():
        break;
    }
  }
}

/// Whether [proof] has the form of a proof of this argument: its premise
/// lines are all from [premises], every other line cites only earlier ones,
/// and [conclusion] is one of its lines. Does not check the rules: see
/// [checkProof].
bool proofFits(Proof proof, List<Expression> premises, Expression conclusion) {
  for (final (i, step) in proof.steps.indexed) {
    if (step.rule == premiseName) {
      if (!premises.contains(step.line) || step.from.isNotEmpty) return false;
    } else if (step.from.isEmpty || step.from.any((n) => n < 1 || n > i)) {
      return false;
    }
  }
  return proof.steps.any((step) => step.line == conclusion);
}

/// Checks [proof] line by line: its premise lines are all from
/// [premises], every other line follows from the earlier lines it cites
/// by the rule it names, and [conclusion] is one of its lines (the last,
/// unless it is a premise).
///
/// Independent of the search, so it can also check proofs from elsewhere.
bool checkProof(Proof proof, List<Expression> premises, Expression conclusion) {
  final steps = proof.steps;
  if (!proofFits(proof, premises, conclusion)) return false;
  for (final step in steps) {
    if (step.rule == premiseName) continue;
    final from = [for (final n in step.from) steps[n - 1].line];
    final parts = <Expression>{};
    _ProofSearch._collectParts(step.line, parts);
    final justified =
        inferenceRules.any(
          (rule) =>
              rule.name == step.rule &&
              rule.arity == from.length &&
              // Citing "2, 1" instead of "1, 2" is not a mistake.
              (rule.derive(from, targets: parts).contains(step.line) ||
                  rule
                      .derive(from.reversed.toList(), targets: parts)
                      .contains(step.line)),
        ) ||
        (from.length == 1 &&
            replacementRules.any(
              (rule) =>
                  rule.name == step.rule &&
                  // Equivalences work both ways, though the search only
                  // uses some of them in one direction.
                  (rule.applyAnywhere(from.single).contains(step.line) ||
                      rule.applyAnywhere(step.line).contains(from.single)),
            ));
    if (!justified) return false;
  }
  return true;
}
