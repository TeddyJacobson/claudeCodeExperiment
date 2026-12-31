import 'dart:convert';

import '../logic/expression.dart';
import '../logic/proof_search.dart';
import '../logic/rules.dart';
import 'claude_client.dart';

/// The rules exactly as the hMax search has them, one per line.
final _rules = [
  'Rules of inference, which apply only to whole lines:',
  for (final rule in inferenceRules) '- ${rule.name}: ${rule.form}',
  '',
  'Rules of replacement, which swap any one part of a single line for an '
      'equivalent, in either direction:',
  // Some rules are stored as two one-way halves; list each name once.
  for (final MapEntry(key: name, value: forms) in {
    for (final rule in replacementRules) rule.name: rule.forms,
  }.entries)
    '- $name: ${forms.join('; ')}',
].join('\n');

final _system =
    '''
You write direct proofs in propositional logic for a discrete math course. The
argument you are given is valid. Derive its conclusion from its premises, in as
few steps as you can, using only these rules:

$_rules

Each step applies one rule once. A step has:
- line: the new statement, written with ¬ ∧ ∨ ⊕ ↑ → ↔ T F, parentheses and the
  argument's own variable names.
- rule: the rule's name, exactly as listed.
- from: the numbers of the earlier lines the rule is applied to, in the order
  the rule's form lists them. Rules of replacement use exactly one line.

Match the forms exactly. Changing the order or grouping of a statement needs
its own step (Commutation or Association), as does adding or removing ¬¬.

The premises are already numbered as the first lines, so do not repeat them:
your first step gets the next number. The last step is the conclusion itself.
If you cannot find a proof, give no steps.''';

final _schema = <String, Object>{
  'type': 'object',
  'properties': {
    'steps': {
      'type': 'array',
      'items': {
        'type': 'object',
        // The names ProofStep.fromJson reads.
        'properties': {
          'line': {'type': 'string'},
          'rule': {
            'type': 'string',
            'enum': [
              ...{
                for (final rule in inferenceRules) rule.name,
                for (final rule in replacementRules) rule.name,
              },
            ],
          },
          'from': {
            'type': 'array',
            'items': {'type': 'integer'},
          },
        },
        'required': ['line', 'rule', 'from'],
        'additionalProperties': false,
      },
    },
  },
  'required': ['steps'],
  'additionalProperties': false,
};

/// Asks Claude for a proof of [conclusion] from [premises], in the same form
/// as [findProof]'s: the premises, then steps that cite earlier lines.
///
/// Only its form is checked, not whether each step really follows; use
/// [checkProof] for that. Throws a [ClaudeException] if Claude gives no
/// usable proof.
Future<Proof> writeProof(
  ClaudeClient claude,
  List<Expression> premises,
  Expression conclusion,
) async {
  final given = [
    for (final premise in {...premises}) ProofStep(premise, premiseName),
  ];
  final answer = await claude.ask(
    system: _system,
    prompt: [
      'Premises:',
      for (final (i, step) in given.indexed) '${i + 1}. ${step.line}',
      '',
      'Conclusion: $conclusion',
    ].join('\n'),
    schema: _schema,
  );

  final List<ProofStep> steps;
  try {
    final json = jsonDecode(answer) as Map<String, dynamic>;
    steps = Proof.fromJson(json['steps'] as List).steps;
  } catch (_) {
    throw const UnusableAnswerException(
      "Claude's answer wasn't a readable proof.",
    );
  }
  if (steps.isEmpty) {
    throw const UnusableAnswerException("Claude couldn't find a proof.");
  }
  // Anything after the conclusion is not part of its proof.
  final end = steps.indexWhere((step) => step.line == conclusion);
  final proof = Proof([...given, ...steps.take(end + 1)], byClaude: true);
  if (!proofFits(proof, premises, conclusion)) {
    throw const UnusableAnswerException(
      "Claude's proof didn't reach the conclusion, or cited lines that "
      "don't exist.",
    );
  }
  return proof;
}
