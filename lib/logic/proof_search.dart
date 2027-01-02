/// Finds a step-by-step proof that a conclusion follows from premises,
/// using the laws in `rules.dart`.
///
/// It is a variation on Dijkstra's shortest path algorithm. Think of every
/// formula as a place on a map, with the premises as the starting points and
/// each use of a rule as a road. The search keeps a list of formulas it can
/// reach but hasn't tried, and always tries the one with the lowest score
/// next: applying every rule to it adds more formulas to the list. Each formula
/// remembers the rule and lines that reached it, which is all a proof needs.
///
/// There are two differences from the textbook algorithm:
///
///  * A rule may need two lines, so a formula's distance (its step count) is
///    one more than the step counts of all the lines it uses added together.
///    A step that several of those lines share is counted once for each, so
///    the count can be too high and a shorter proof can be passed over.
///    Counting exactly would mean keeping many ways to reach every formula,
///    which could take an enormous amount of memory.
///  * The score is the step count plus the formula's size. Few steps keep
///    proofs short, and short formulas lead to fewer dead ends. The first proof
///    found may not be the shortest, though (see `_enough`).
///
/// Size alone would keep the search from ever getting to long formulas, so
/// pieces of the argument count as size 1, and every fifth formula is picked
/// by step count only, like plain Dijkstra. Measured: each part of this
/// proves arguments that the others don't.
///
/// Nothing here estimates how close a formula is to the conclusion.
///
/// A short search backward from the conclusion comes first. It finds formulas
/// that lead to the conclusion in a few steps, mostly by replacements (which
/// work both ways). The forward search can then finish at any of them, which
/// is much nearer than the conclusion itself.
///
/// Without limits there would be endless new formulas (p, p ∨ q,
/// (p ∨ q) ∨ q...), so the search only keeps formulas no bigger than
/// about twice the largest premise or conclusion, lets Addition and Conjunction
/// build only pieces of the argument (or formulas a replacement or two
/// away from one), and gives up after its limit.
library;

import 'dart:collection';
import 'dart:math';

import 'expression.dart';
import 'proof.dart';
import 'rules.dart';

/// How many different formulas [searchForProof] tries before giving up, unless
/// told otherwise.
const defaultSearchLimit = 5000;

/// [searchForProof] also gives up after this long, whatever its limit: a few
/// very long arguments would otherwise take many minutes.
const maxSearchTime = Duration(minutes: 1);

/// Why a search ended without a proof.
enum NoProofReason {
  /// There was nothing to start from.
  noPremises,

  /// It ran for as long as it may.
  time,

  /// It tried as many formulas as it may; a higher limit could help.
  limit,

  /// It tried every formula it can build from these premises.
  exhausted,
}

/// A proof, or the reason why there is none.
typedef SearchResult = ({Proof? proof, NoProofReason? reason});

/// Searches for a proof of [conclusion] from [premises], giving up after
/// [limit] formulas or [maxTime]. A higher limit can find more proofs, but
/// takes longer to give up. Only tests change [maxTime].
///
/// Only call this for valid arguments (see `validity.dart`): for invalid
/// ones it always searches until it has to give up.
SearchResult searchForProof(
  List<Expression> premises,
  Expression conclusion, {
  int limit = defaultSearchLimit,
  Duration maxTime = maxSearchTime,
}) {
  if (premises.isEmpty) {
    return (proof: null, reason: NoProofReason.noPremises);
  }
  final search = _ProofSearch(premises, conclusion, limit, maxTime);
  final proof = search.run();
  return (proof: proof, reason: proof == null ? search.stopReason : null);
}

/// The proof from [searchForProof], for when the reason doesn't matter.
Proof? findProof(
  List<Expression> premises,
  Expression conclusion, {
  int limit = defaultSearchLimit,
}) => searchForProof(premises, conclusion, limit: limit).proof;

/// The way to reach a formula in the fewest steps found so far.
class _Derivation {
  const _Derivation(this.rule, this.from, this.stepCount);

  final String rule;
  final List<Expression> from;

  /// See the library comment. A step counts again each time its line is used.
  final int stepCount;
}

/// The next step on the way from a formula to the conclusion.
class _Route {
  const _Route(this.rule, this.next, this.length);

  final String rule;

  /// The line it makes; null for the conclusion itself.
  final Expression? next;

  /// How many steps are left.
  final int length;
}

/// Formulas in order of a score, lowest first; those added first win ties.
class _ScoreQueue {
  final _byScore = SplayTreeMap<int, Queue<(Expression, _Derivation)>>();

  bool get isNotEmpty => _byScore.isNotEmpty;

  void add(int score, Expression formula, _Derivation derivation) =>
      _byScore.putIfAbsent(score, Queue.new).add((formula, derivation));

  (Expression, _Derivation) removeFirst() {
    final score = _byScore.firstKey()!;
    final sameScore = _byScore[score]!;
    final first = sameScore.removeFirst();
    if (sameScore.isEmpty) _byScore.remove(score);
    return first;
  }

  void clear() => _byScore.clear();
}

class _ProofSearch {
  _ProofSearch(this.premises, this.conclusion, this.limit, this.maxTime) {
    final argument = [...premises, conclusion];
    _sizeLimit = [
      for (final formula in argument) ...[
        2 * formula.size + 1,
        // ⊕ and ↔ are short but what they stand for is not, and a proof needs
        // room to write one out at a time.
        formula.size + _writingOutAdds(formula),
      ],
    ].reduce(max);

    final parts = {for (final formula in argument) ...formula.parts};
    _pieces = parts.toSet();
    _addWrittenOut(parts);
    _targets.addAll(parts);
    _addVariants(parts);
    _searchBackward();
    _targets.addAll(_routes.keys);
    // Any part ∨ the conclusion, for Addition: from contradictory premises
    // p and ¬p, a proof goes p ∨ C, then C by disjunctive syllogism.
    for (final part in parts) {
      _targets.add(Binary(BinaryOperator.or, part, conclusion));
    }
  }

  /// Adds to [parts] what each p ⊕ q and p ↔ q in it can be written out as.
  ///
  /// The two are each other's negation, so a proof about either may need to
  /// build both: p ⊕ q from (p ∨ q) ∧ ¬(p ∧ q), and p ↔ q from both sides
  /// being true, p ∧ q, or both false, ¬p ∧ ¬q.
  static void _addWrittenOut(Set<Expression> parts) {
    for (final part in parts.toList()) {
      if (part case Binary(
        operator: BinaryOperator.xor || BinaryOperator.iff,
        :final left,
        :final right,
      )) {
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
        if (room < 0 || _outOfTime) return;
      }
      frontier = variants;
    }
  }

  /// The most that all variants in [_targets] may add up to in size. Ordinary
  /// arguments stay far below this.
  static const _maxTargetSize = 2000000;

  static final _oneLineRules = [
    for (final rule in inferenceRules)
      if (rule.arity == 1) rule,
  ];
  static final _twoLineRules = [
    for (final rule in inferenceRules)
      if (rule.arity == 2) rule,
  ];

  final List<Expression> premises;
  final Expression conclusion;
  final int limit;
  final Duration maxTime;

  /// What Addition and Conjunction may build (see the constructor).
  final _targets = <Expression>{};

  /// Every formula inside the premises and the conclusion, and they
  /// themselves.
  late final Set<Expression> _pieces;

  /// The largest formula the search keeps (see the library comment).
  late final int _sizeLimit;

  /// The backward half of the search: formulas that a few one-line steps turn
  /// into the conclusion, with the shortest way to do it. Reaching any of them
  /// finishes the proof.
  final _routes = <Expression, _Route>{};

  /// How many formulas to search backward. Measured: a wider search proves
  /// hardly any more, and makes the forward half build too much.
  static const _backwardLimit = 300;

  /// Fills [_routes], nearest first.
  void _searchBackward() {
    _routes[conclusion] = const _Route('', null, 0);
    var room = _maxTargetSize;
    var frontier = [conclusion];
    while (frontier.isNotEmpty) {
      final further = <Expression>[];
      for (final formula in frontier) {
        final length = _routes[formula]!.length + 1;
        void add(Expression from, String rule) {
          if (from.size > _sizeLimit || _routes.containsKey(from)) return;
          _routes[from] = _Route(rule, formula, length);
          further.add(from);
          room -= from.size;
        }

        for (final rule in replacementRules) {
          // Equivalences work both ways, so what the rule makes of a formula
          // can also be turned back into it.
          for (final result in rule.applyAnywhere(formula)) {
            add(result, rule.name);
          }
        }
        if (formula case Binary(operator: BinaryOperator.or, :final left)) {
          add(left, 'Addition');
        }
        // Not among the replacements, which only use this one to simplify.
        add(Binary(BinaryOperator.or, formula, formula), 'Tautology');
        if (_routes.length >= _backwardLimit || room < 0) return;
        if (_outOfTime) return;
      }
      frontier = further;
    }
  }

  /// The shortest proof found so far, its step count, and how many formulas
  /// to settle before accepting it. The first way the two halves meet is often
  /// not the shortest, so the search goes on until it is four times as large.
  Proof? _best;
  var _bestStepCount = 0;
  var _enough = 0;

  /// Forward and backward search have met at [formula].
  void _meet(Expression formula, _Derivation derivation) {
    final stepCount = derivation.stepCount + _routes[formula]!.length;
    if (_best != null && stepCount >= _bestStepCount) return;
    if (_best == null) _enough = 4 * _settled.length;
    _best = _extractProof(formula);
    _bestStepCount = stepCount;
  }

  /// Settled formulas: their derivation is final.
  final _settled = <Expression, _Derivation>{};

  /// The best derivation found so far of each formula not settled yet.
  final _waiting = <Expression, _Derivation>{};

  /// The formulas in [_waiting], by [_score] and by step count alone. Places
  /// of formulas settled or reached in fewer steps since are still in there.
  final _queue = _ScoreQueue();
  final _queueBySteps = _ScoreQueue();

  /// One formula in this many is taken from [_queueBySteps].
  static const _pickByStepsEvery = 5;
  var _picks = 0;

  /// The sizes of all formulas in [_waiting] together, and the most that
  /// [_pruneWaiting] leaves.
  var _waitingSize = 0;
  static const _maxWaitingSize = 1000000;

  // Settled formulas indexed by shape, to find the partner lines a
  // two-line rule needs without trying every pair.
  final _implicationsByAntecedent = <Expression, List<Expression>>{};
  final _implicationsByConsequent = <Expression, List<Expression>>{};
  final _disjunctionsByLeft = <Expression, List<Expression>>{};
  final _disjunctionsByRight = <Expression, List<Expression>>{};

  /// (p → q) ∧ (r → s) lines, by the p ∨ r they need.
  final _dilemmasByDisjunction = <Expression, List<Expression>>{};

  /// Addition targets, by the side Addition starts from.
  final _additionTargetsByLeft = <Expression, Set<Expression>>{};

  /// Conjunction targets, by each of their two sides.
  final _conjunctionTargetsByPart = <Expression, List<Binary>>{};

  final _clock = Stopwatch()..start();

  bool get _outOfTime => _clock.elapsed > maxTime;
  bool get _atLimit => _settled.length >= limit;

  /// Why [run] stopped, if it found no proof. Time comes first, because then
  /// a higher limit would not have helped.
  NoProofReason get stopReason => _outOfTime
      ? NoProofReason.time
      : _atLimit
      ? NoProofReason.limit
      : NoProofReason.exhausted;

  Proof? run() {
    for (final target in _targets) {
      if (target case Binary(operator: BinaryOperator.and, :final left)) {
        _conjunctionTargetsByPart.putIfAbsent(left, () => []).add(target);
        _conjunctionTargetsByPart
            .putIfAbsent(target.right, () => [])
            .add(target);
      }
      if (target case Binary(operator: BinaryOperator.or, :final left)) {
        _additionTargetsByLeft.putIfAbsent(left, () => {}).add(target);
      }
    }

    const given = _Derivation(premiseName, [], 0);
    for (final premise in premises) {
      if (!_settled.containsKey(premise)) _settled[premise] = given;
    }
    for (final premise in _settled.keys.toList()) {
      if (_routes.containsKey(premise)) _meet(premise, given);
    }
    for (final premise in _settled.keys.toList()) {
      _settle(premise, given);
    }

    while (true) {
      final next = _takeNext();
      if (next == null) return _best;
      final (formula, derivation) = next;
      if (_best != null) {
        if (_settled.length >= _enough) return _best;
        // Can't be part of a shorter proof.
        if (derivation.stepCount >= _bestStepCount) continue;
      }
      if (_outOfTime || _atLimit) return _best;
      _settle(formula, derivation);
    }
  }

  /// Removes the formula to try next from those waiting; null if there are
  /// none.
  (Expression, _Derivation)? _takeNext() {
    final queue = ++_picks % _pickByStepsEvery == 0 ? _queueBySteps : _queue;
    while (queue.isNotEmpty) {
      final next = queue.removeFirst();
      final (formula, derivation) = next;
      // Skips places that are out of date.
      if (!identical(_waiting[formula], derivation)) continue;
      _waiting.remove(formula);
      _waitingSize -= formula.size;
      return next;
    }
    return null;
  }

  /// See the library comment.
  int _score(Expression formula, _Derivation derivation) =>
      derivation.stepCount + (_pieces.contains(formula) ? 1 : formula.size);

  /// Adds [formula] to those waiting, or gives it a better [derivation].
  void _addWaiting(Expression formula, _Derivation derivation) {
    if (!_waiting.containsKey(formula)) _waitingSize += formula.size;
    _waiting[formula] = derivation;
    _queue.add(_score(formula, derivation), formula, derivation);
    _queueBySteps.add(derivation.stepCount, formula, derivation);
  }

  void _settle(Expression formula, _Derivation derivation) {
    _settled[formula] = derivation;
    _index(formula);

    final targets = _additionTargetsByLeft[formula] ?? const {};
    for (final rule in _oneLineRules) {
      for (final result in rule.derive([formula], targets: targets)) {
        _offer(result, rule.name, [formula]);
      }
    }
    for (final rule in replacementRules) {
      for (final result in rule.applyAnywhere(formula)) {
        _offer(result, rule.name, [formula]);
      }
    }
    for (final partner in _partners(formula)) {
      for (final rule in _twoLineRules) {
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
    var stepCount = 1;
    for (final line in from) {
      stepCount += _settled[line]!.stepCount;
    }
    final known = _waiting[formula];
    if (known != null && known.stepCount <= stepCount) return;
    final derivation = _Derivation(rule, from, stepCount);
    _addWaiting(formula, derivation);
    if (_routes.containsKey(formula)) _meet(formula, derivation);
    if (_waiting.length > 2 * limit || _waitingSize > 2 * _maxWaitingSize) {
      _pruneWaiting();
    }
  }

  /// Forgets the waiting formulas with the highest scores, to save memory.
  ///
  /// It keeps as many as the limit still lets the search try, so it would
  /// hardly ever have got to the rest. Only very long formulas also reach
  /// [_maxWaitingSize].
  void _pruneWaiting() {
    final byScore = _waiting.entries.toList()
      ..sort(
        (a, b) => _score(a.key, a.value).compareTo(_score(b.key, b.value)),
      );
    _waiting.clear();
    _queue.clear();
    _queueBySteps.clear();
    _waitingSize = 0;
    for (final MapEntry(key: formula, value: derivation) in byScore.take(
      limit - _settled.length + 1,
    )) {
      if (_waitingSize > _maxWaitingSize) break;
      _addWaiting(formula, derivation);
    }
  }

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

  /// Lists the premises, then every line [meeting] depends on, each after the
  /// lines it uses, then the steps from there to the conclusion.
  Proof _extractProof(Expression meeting) {
    final steps = <ProofStep>[];
    final numbers = <Expression, int>{};

    for (final premise in premises) {
      if (numbers.containsKey(premise)) continue;
      steps.add(ProofStep(premise, premiseName));
      numbers[premise] = steps.length;
    }

    void visit(Expression formula) {
      if (numbers.containsKey(formula)) return;
      final derivation = _settled[formula] ?? _waiting[formula]!;
      derivation.from.forEach(visit);
      steps.add(
        ProofStep(formula, derivation.rule, [
          for (final line in derivation.from) numbers[line]!,
        ]),
      );
      numbers[formula] = steps.length;
    }

    visit(meeting);
    for (
      var formula = meeting, route = _routes[meeting]!;
      formula != conclusion;
      formula = route.next!, route = _routes[formula]!
    ) {
      final next = route.next!;
      if (numbers.containsKey(next)) continue;
      steps.add(ProofStep(next, route.rule, [numbers[formula]!]));
      numbers[next] = steps.length;
    }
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
}
