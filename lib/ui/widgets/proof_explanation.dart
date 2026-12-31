import 'package:flutter/material.dart';

import '../../ai/claude_client.dart';
import '../../ai/proof_explainer.dart';
import '../../logic/expression.dart';
import '../../logic/proof_search.dart';
import '../models/api_key_store.dart';
import '../models/app_settings.dart';
import '../models/notifier_scope.dart';

/// Shows Claude's [explanation] of [proof] or, before there is one, an
/// "Explain proof" button that asks for it and reports it to [onExplained].
/// Takes no space unless the user has turned explanations on. Asking also
/// needs an API key; reading an explanation they already have does not.
///
/// Claude is asked only on a tap, never on its own, since each explanation
/// costs the user a little. Give each proof its own [key] so an answer
/// that arrives late is never taken for another proof's.
class ProofExplanation extends StatefulWidget {
  const ProofExplanation({
    super.key,
    required this.proof,
    required this.conclusion,
    required this.explanation,
    required this.onExplained,
  });

  final Proof proof;
  final Expression conclusion;
  final String? explanation;
  final ValueChanged<String> onExplained;

  @override
  State<ProofExplanation> createState() => _ProofExplanationState();
}

class _ProofExplanationState extends State<ProofExplanation> {
  /// The question being answered; null when none is.
  ClaudeClient? _asking;
  String? _error;

  @override
  void dispose() {
    _asking?.close();
    super.dispose();
  }

  Future<void> _explain(String apiKey) async {
    final claude = ClaudeClient(apiKey);
    setState(() {
      _asking = claude;
      _error = null;
    });
    String? explanation, error;
    try {
      explanation = await explainProof(claude, widget.proof, widget.conclusion);
    } on ClaudeException catch (e) {
      error = e.message;
    } finally {
      claude.close();
    }
    if (!mounted) return;
    setState(() {
      _asking = null;
      _error = error;
    });
    if (explanation != null) widget.onExplained(explanation);
  }

  @override
  Widget build(BuildContext context) {
    final apiKey = NotifierScope.of<ApiKeyStore>(context).key;
    final explanation = widget.explanation;
    if (!AppSettings.of(context).showExplanations ||
        (explanation == null && apiKey == null)) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (explanation != null) ...[
            Text('Explanation', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            SelectableText(explanation),
            const SizedBox(height: 8),
            Text(
              'Written by Claude, which can make mistakes.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ] else ...[
            if (_error case final error?)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  error,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
            OutlinedButton.icon(
              onPressed: _asking == null ? () => _explain(apiKey!) : null,
              icon: _asking == null
                  ? const Icon(Icons.auto_awesome_outlined)
                  : const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
              label: Text(
                _asking != null
                    ? 'Asking Claude...'
                    : _error != null
                    ? 'Try again'
                    : 'Explain proof',
              ),
            ),
          ],
        ],
      ),
    );
  }
}
