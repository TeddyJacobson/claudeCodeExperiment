import '../logic/expression.dart';
import '../logic/proof_search.dart';
import 'claude_client.dart';

const _system = '''
You explain finished propositional logic proofs to a student in a first
discrete math course. The proof you are given is already checked and correct.

Start with one or two sentences on the overall idea of the proof. Then go
through the steps after the premises in order, each as its own short paragraph
starting with "Step N:". Say what the rule named in the justification does and
how it applies to the lines it cites, in plain language. Do not add, skip or
change steps.

Write plain text only, with no Markdown or LaTeX, because the app shows it as
is. Use the same symbols as the proof.''';

/// Asks Claude to explain [proof] of [conclusion] in plain language.
/// Throws a [ClaudeException] if that fails.
Future<String> explainProof(
  ClaudeClient claude,
  Proof proof,
  Expression conclusion,
) => claude.ask(
  system: _system,
  prompt: [
    'Conclusion to prove: $conclusion',
    '',
    'Proof (step. statement [justification]):',
    for (final (i, step) in proof.steps.indexed)
      '${i + 1}. ${step.line} [${step.justification}]',
  ].join('\n'),
  // The reasoning is already in the proof, so little thinking is needed.
  effort: 'low',
);
