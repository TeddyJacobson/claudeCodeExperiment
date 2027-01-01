/// A step-by-step proof, and the checker that judges one.
///
/// Kept apart from the search in `proof_search.dart`, so that a mistake there
/// can't also hide itself here.
library;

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

  /// Written by Claude, so its steps may be wrong, unlike those of the app's
  /// own search.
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
    final parts = step.line.parts;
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
