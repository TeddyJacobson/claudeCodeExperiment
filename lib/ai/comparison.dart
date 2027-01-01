import '../logic/expression.dart';
import '../logic/parser.dart';
import '../logic/proof.dart';
import '../logic/proof_search.dart';
import 'claude_client.dart';
import 'proof_writer.dart';

/// An argument both methods are asked to prove.
class ComparisonArgument {
  ComparisonArgument(List<String> premises, String conclusion)
    : premises = [for (final p in premises) parseProposition(p)],
      conclusion = parseProposition(conclusion);

  final List<Expression> premises;
  final Expression conclusion;

  @override
  String toString() => '${premises.join(', ')} ∴ $conclusion';
}

/// The arguments compared, from easy to hard. All are valid.
final comparisonArguments = [
  ComparisonArgument(['p -> q', 'q -> r', 'p'], 'r'),
  ComparisonArgument(['p -> q', 'r -> s', 'p || r'], 'q || s'),
  ComparisonArgument(['~p & q', 'r -> p', '~r -> s', 's -> t'], 't'),
  ComparisonArgument(['p <-> q', 'q <-> r'], 'p <-> r'),
  ComparisonArgument(['p -> q', 'p -> r', '~(q & r)', 's || p'], 's'),
];

/// How one method did on one argument. [steps] is the length of its proof,
/// premises included and right or wrong; null if it gave none.
typedef Attempt = ({Duration time, bool correct, int? steps});

/// Times the app's own search on [argument], with its default limit so that
/// results can be compared between runs.
Attempt attemptWithSolver(ComparisonArgument argument) {
  final watch = Stopwatch()..start();
  final proof = findProof(argument.premises, argument.conclusion);
  return _score(argument, watch.elapsed, proof);
}

/// Times Claude on [argument], including the trip over the internet.
///
/// An answer that is no use as a proof counts as incorrect. Throws a
/// [ClaudeException] if there was no answer to judge (e.g. no internet).
Future<Attempt> attemptWithClaude(
  ClaudeClient claude,
  ComparisonArgument argument,
) async {
  final watch = Stopwatch()..start();
  Proof? proof;
  try {
    proof = await writeProof(claude, argument.premises, argument.conclusion);
  } on UnusableAnswerException {
    // Scored below, as no proof.
  }
  return _score(argument, watch.elapsed, proof);
}

/// Both methods are judged by the same checker.
Attempt _score(ComparisonArgument argument, Duration time, Proof? proof) => (
  time: time,
  correct:
      proof != null &&
      checkProof(proof, argument.premises, argument.conclusion),
  steps: proof?.steps.length,
);
