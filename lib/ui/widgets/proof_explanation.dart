import 'package:flutter/material.dart';

import '../../ai/claude_client.dart';
import '../../ai/proof_explainer.dart';
import '../../logic/expression.dart';
import '../../logic/proof_search.dart';
import '../models/api_key_store.dart';
import '../models/app_settings.dart';
import '../models/notifier_scope.dart';

/// An "Explain proof" button that asks Claude to explain [proof], then
/// shows the answer. Takes no space unless the user has turned AI
/// explanations on and entered an API key.
///
/// Claude is asked only on a tap, never on its own, since each explanation
/// costs the user a little. Give each proof its own [key] so an explanation
/// never outlives its proof.
class ProofExplanation extends StatefulWidget {
  const ProofExplanation({
    super.key,
    required this.proof,
    required this.conclusion,
  });

  final Proof proof;
  final Expression conclusion;

  @override
  State<ProofExplanation> createState() => _ProofExplanationState();
}

class _ProofExplanationState extends State<ProofExplanation> {
  /// The question being answered; null when none is.
  ClaudeClient? _asking;
  String? _explanation;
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
      _explanation = explanation;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final apiKey = NotifierScope.of<ApiKeyStore>(context).key;
    if (!AppSettings.of(context).showExplanations || apiKey == null) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_explanation case final explanation?) ...[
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
              onPressed: _asking == null ? () => _explain(apiKey) : null,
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
