import 'package:flutter/material.dart';

import '../../logic/expression.dart';
import '../../logic/proof.dart';
import '../../logic/proof_search.dart';
import '../../logic/validity.dart';
import '../models/app_settings.dart';
import '../theme/truth_colors.dart';
import 'claude_note.dart';
import 'proof_explanation.dart';
import 'ruled_table.dart';

/// The result of "Generate proof": valid with its proof, or invalid with
/// the row of truth values that shows it.
class VerdictCard extends StatelessWidget {
  const VerdictCard({
    super.key,
    required this.verdict,
    required this.proof,
    required this.noProofReason,
    required this.explanation,
    required this.onExplained,
    required this.conclusion,
    required this.useBinary,
  });

  final Validity verdict;

  /// The proof of a valid argument, if one was found.
  final Proof? proof;

  /// Why there is no [proof] of a valid argument.
  final NoProofReason? noProofReason;

  /// Claude's explanation of [proof], if there is one yet, and what to do
  /// with a new one.
  final String? explanation;
  final ValueChanged<String> onExplained;

  /// What the argument set out to prove.
  final Expression conclusion;

  /// Show truth values as 1/0 (the app setting).
  final bool useBinary;

  /// Says why there is no proof. Only suggests raising the search limit if
  /// that could help and it isn't at its highest already.
  String _noProofText(BuildContext context) {
    if (noProofReason == NoProofReason.noPremises) {
      return 'The conclusion is always true, but the solver needs at least '
          'one premise to build a proof from.';
    }
    final atHighestLimit =
        AppSettings.of(context).searchLimit ==
        AppSettings.searchLimitOptions.last;
    final why = switch (noProofReason) {
      NoProofReason.time =>
        'the solver ran out of time. It stops looking for a proof after '
            '${maxSearchTime.inMinutes} minute.',
      NoProofReason.limit when atHighestLimit =>
        'no proof was found, even with the highest search limit.',
      NoProofReason.limit =>
        'no proof was found within the search limit. You can raise it in '
            'Settings.',
      _ =>
        'no proof was found after trying every formula the solver could '
            'build.',
    };
    return 'The conclusion follows from the premises, but $why';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final truthColors = TruthColors.of(context);
    final (icon, color, title, body) = switch (verdict) {
      Valid() => (
        Icons.check_circle_outline,
        truthColors.trueColor,
        'Valid argument',
        TextSpan(
          text: proof != null
              ? 'The conclusion follows from the premises:'
              : _noProofText(context),
        ),
      ),
      Invalid(:final counterexample) => (
        Icons.cancel_outlined,
        truthColors.falseColor,
        'Invalid argument',
        TextSpan(
          children: [
            const TextSpan(text: 'No proof exists. When '),
            // e.g. "p = F, q = T", with the values in their truth colours.
            truthColors.highlightConstants(
              [
                for (final MapEntry(:key, :value) in counterexample.entries)
                  '$key = ${value ? 'T' : 'F'}',
              ].join(', '),
              binary: useBinary,
            ),
            const TextSpan(
              text: ', every premise is true but the conclusion is false.',
            ),
          ],
        ),
      ),
    };
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color),
                const SizedBox(width: 8),
                // Wraps if a large font size makes it too wide.
                Expanded(
                  child: Text(title, style: theme.textTheme.titleMedium),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text.rich(body),
            if (proof case final proof?) ...[
              const SizedBox(height: 12),
              _ProofTable(proof: proof, useBinary: useBinary),
              if (proof.byClaude) ...[
                const SizedBox(height: 8),
                const ClaudeNote('Deduced'),
              ],
              ProofExplanation(
                key: ObjectKey(proof),
                proof: proof,
                conclusion: conclusion,
                explanation: explanation,
                onExplained: onExplained,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A proof as a ruled table: step number, the line, and its justification.
class _ProofTable extends StatelessWidget {
  const _ProofTable({required this.proof, required this.useBinary});

  final Proof proof;
  final bool useBinary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final truthColors = TruthColors.of(context);
    return RuledTable(
      headers: const ['Step', 'Statement', 'Justification'],
      // The step column is only as wide as it needs to be; the others
      // share the rest and wrap on narrow phones.
      columnWidths: const {0: IntrinsicColumnWidth()},
      centered: const {0},
      rows: [
        for (final (i, step) in proof.steps.indexed)
          [
            Text('${i + 1}'),
            Text.rich(
              truthColors.highlightConstants(
                step.line.toString(),
                binary: useBinary,
              ),
            ),
            Text(step.justification, style: theme.textTheme.bodySmall),
          ],
      ],
    );
  }
}
