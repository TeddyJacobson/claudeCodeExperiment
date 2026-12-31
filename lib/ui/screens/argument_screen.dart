import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../ai/claude_client.dart';
import '../../ai/proof_writer.dart';
import '../../logic/expression.dart';
import '../../logic/proof_search.dart';
import '../../logic/validity.dart';
import '../models/api_key_store.dart';
import '../models/app_settings.dart';
import '../models/argument_library.dart';
import '../models/notifier_scope.dart';
import '../models/proposition_input.dart';
import '../models/proposition_list.dart';
import '../models/saved_argument.dart';
import '../models/saved_item.dart';
import '../theme/truth_colors.dart';
import '../utils/background_search.dart';
import '../widgets/claude_widgets.dart';
import '../widgets/editor_scaffold.dart';
import '../widgets/proof_explanation.dart';
import '../widgets/proposition_field.dart';
import '../widgets/proposition_field_list.dart';
import '../widgets/ruled_table.dart';
import '../widgets/rules_dialog.dart';
import '../widgets/scrollbar_view.dart';
import '../widgets/symbol_toolbar.dart';
import '../widgets/syntax_help_dialog.dart';

/// The Direct Proof Solver editor: the user enters premises and a
/// conclusion, in fields that work like the truth table's propositions.
///
/// The name, Save button and unsaved-changes check come from
/// [EditorScaffold]. "Generate proof" first checks validity with a truth
/// table: an invalid argument gets a counterexample, a valid one a
/// step-by-step proof, found by the hMax search (`logic/proof_search.dart`)
/// or written by Claude (`ai/proof_writer.dart`), as chosen in Settings.
class ArgumentScreen extends StatefulWidget {
  /// Opens [argument] for editing, or a blank new one if it is null.
  const ArgumentScreen({super.key, this.argument});

  final SavedArgument? argument;

  @override
  State<ArgumentScreen> createState() => _ArgumentScreenState();
}

/// What a save stores besides the name, used to tell whether there are
/// unsaved changes.
typedef _Content = ({
  List<String> premises,
  String conclusion,
  Proof? proof,
  String? explanation,
});

/// Work on finding a proof.
class _Job {
  _Job(this.label, {required this.cancel});

  /// What the button says meanwhile.
  final String label;

  final VoidCallback cancel;
}

class _ArgumentScreenState extends State<ArgumentScreen> {
  /// Same id as the opened argument, or a new one; saving again updates it.
  late final String _id = widget.argument?.id ?? SavedItem.newId();

  late final PropositionList _premises;
  late final PropositionInput _conclusion;

  /// The content as last saved (or as opened), to detect unsaved changes.
  late _Content _savedContent;

  /// The last "Generate proof" verdict; cleared whenever the argument
  /// changes, so it never describes text that is no longer there.
  Validity? _verdict;

  /// Why there is no result (e.g. too many variables, or Claude could not be
  /// reached).
  String? _verdictError;

  /// The proof found for a valid argument; null if the search gave up.
  Proof? _proof;

  /// The proof being worked on; null when none is.
  _Job? _job;

  /// Claude's explanation of [_proof], once the user has asked for it.
  String? _explanation;

  @override
  void initState() {
    super.initState();
    final argument = widget.argument;
    _premises = PropositionList(
      onChanged: _onArgumentChanged,
      texts: argument?.premises ?? const [],
    );
    // Tracked by the premise list too, so parse errors show as they are
    // typed and the symbol buttons can type into it.
    _conclusion = PropositionInput(argument?.conclusion ?? '');
    _premises.track(_conclusion);
    _showSavedProof(argument);
    _savedContent = _content;
  }

  @override
  void dispose() {
    _job?.cancel();
    _premises.dispose();
    _conclusion.dispose();
    super.dispose();
  }

  /// Shows the proof saved with [argument] and its explanation, unless the
  /// proof does not prove it (e.g. damaged storage). Claude's proofs may have
  /// wrong steps, so those only have to fit the argument.
  void _showSavedProof(SavedArgument? argument) {
    final proof = argument?.proof;
    final conclusion = _conclusion.expression;
    if (proof == null || conclusion == null) return;
    final check = proof.byClaude ? proofFits : checkProof;
    if (!check(proof, _premises.expressions, conclusion)) return;
    _proof = proof;
    _explanation = argument?.explanation;
    _verdict = const Valid();
  }

  void _onArgumentChanged() => setState(() {
    _verdict = null;
    _verdictError = null;
    _proof = null;
    _explanation = null;
    // A proof of the old argument is no use any more.
    _job?.cancel();
    _job = null;
  });

  /// Ready to check: a conclusion that parses, and no premise with an
  /// error (blank premises are ignored).
  bool get _canGenerate =>
      _conclusion.expression != null &&
      _premises.inputs.every((input) => input.error == null);

  Future<void> _generateProof() async {
    final premises = _premises.expressions;
    final conclusion = _conclusion.expression!;
    final settings = AppSettings.read(context);
    final apiKey = settings.proveWithClaude
        ? NotifierScope.read<ApiKeyStore>(context).key
        : null;
    try {
      // Always a truth table: it is instant and never wrong.
      final verdict = checkValidity(premises, conclusion);
      // Only a valid argument has a proof to look for.
      if (verdict is! Valid) {
        setState(() => _showResult(verdict, null));
        return;
      }
    } on ArgumentError catch (e) {
      setState(() {
        _verdict = null;
        _verdictError = e.message.toString();
      });
      return;
    }
    // Claude is only worth asking when there is something to deduce.
    if (apiKey != null &&
        premises.isNotEmpty &&
        !premises.contains(conclusion)) {
      final claude = ClaudeClient(apiKey);
      await _waitForProof(
        _Job('Asking Claude...', cancel: claude.close),
        writeProof(claude, premises, conclusion),
      );
    } else {
      await _waitForProof(
        // A search can't be stopped early; its result is just ignored.
        _Job('Searching...', cancel: () {}),
        findProofInBackground(premises, conclusion, settings.searchLimits),
      );
    }
  }

  /// Shows [result] once it is ready, unless [job] was dropped meanwhile. Any
  /// proof already showing stays until then, so a failure loses nothing.
  Future<void> _waitForProof(_Job job, Future<Proof?> result) async {
    setState(() {
      _job = job;
      _verdictError = null;
    });
    Proof? proof;
    String? error;
    try {
      proof = await result;
    } on ClaudeException catch (e) {
      error = e.message;
    } finally {
      job.cancel();
    }
    // Left the editor, or changed the argument meanwhile.
    if (!mounted || _job != job) return;
    setState(() {
      _job = null;
      if (error == null) {
        _showResult(const Valid(), proof);
      } else {
        _verdictError = error;
      }
    });
  }

  void _showResult(Validity verdict, Proof? proof) {
    _verdict = verdict;
    _verdictError = null;
    _setProof(proof);
  }

  /// Makes [found] the current proof. If it is the same as the one showing or
  /// the one last saved, that one's explanation (which cost the user money)
  /// is kept.
  void _setProof(Proof? found) {
    String? explanation;
    for (final known in [_content, _savedContent]) {
      if (_sameProof(known.proof, found)) explanation ??= known.explanation;
    }
    _proof = found;
    _explanation = explanation;
  }

  /// Whether two proofs have the same steps and came from the same place.
  static bool _sameProof(Proof? a, Proof? b) =>
      '$a' == '$b' && a?.byClaude == b?.byClaude;

  _Content get _content => (
    premises: _premises.texts,
    conclusion: _conclusion.controller.text,
    proof: _proof,
    explanation: _explanation,
  );

  bool _hasUnsavedContent() {
    final now = _content;
    return now.conclusion != _savedContent.conclusion ||
        !listEquals(now.premises, _savedContent.premises) ||
        // A new proof or explanation is worth keeping; generating the same
        // proof again, or losing it to an edit that was undone, is not a
        // change.
        (now.proof != null && !_sameProof(now.proof, _savedContent.proof)) ||
        (now.explanation != null &&
            now.explanation != _savedContent.explanation);
  }

  /// Saves the argument under [name] and timestamps it.
  void _save(String name) {
    final content = _content;
    NotifierScope.read<ArgumentLibrary>(context).save(
      SavedArgument(
        id: _id,
        name: name,
        premises: content.premises,
        conclusion: content.conclusion,
        proof: content.proof,
        explanation: content.explanation,
        lastEdited: DateTime.now(),
      ),
    );
    _savedContent = content;
  }

  @override
  Widget build(BuildContext context) {
    final useBinary = AppSettings.of(context).useBinary;
    return EditorScaffold(
      initialName: widget.argument?.name,
      hasUnsavedContent: _hasUnsavedContent,
      onSave: _save,
      actions: [
        IconButton(
          tooltip: 'Syntax help',
          icon: const Icon(Icons.help_outline),
          onPressed: () => showSyntaxHelp(
            context,
            intro:
                'Enter what you know as premises, one per field, and what '
                'you want to show in the Conclusion field. Variables are '
                'names like p, q, r or p1. Use "Add premise" (or press Enter '
                'in a premise) to add another premise.',
          ),
        ),
        IconButton(
          tooltip: 'Rules',
          icon: const Icon(Icons.menu_book_outlined),
          onPressed: () => showRules(context, useBinary: useBinary),
        ),
      ],
      body: ScrollbarView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PropositionFieldList(list: _premises, label: 'Premise'),
            const SizedBox(height: 8),
            // Exactly one conclusion, so its trash button clears it.
            PropositionField(
              input: _conclusion,
              label: 'Conclusion',
              removeTooltip: 'Clear conclusion',
              onRemove: _conclusion.controller.clear,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                FilledButton.tonalIcon(
                  onPressed: _premises.add,
                  icon: const Icon(Icons.add),
                  label: const Text('Add premise'),
                ),
                SymbolToolbar(
                  onInsert: _premises.insertSymbol,
                  useBinary: useBinary,
                ),
              ],
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
              // Disabled until there is a conclusion and nothing has an
              // error, and while a proof is being worked on.
              onPressed: _canGenerate && _job == null ? _generateProof : null,
              icon: _job == null
                  ? const Icon(Icons.play_arrow)
                  : const BusyIcon(),
              label: Text(_job?.label ?? 'Generate proof'),
            ),
            if (_verdictError case final error?)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Text(error, textAlign: TextAlign.center),
              ),
            if (_verdict case final verdict?)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: _VerdictCard(
                  verdict: verdict,
                  proof: _proof,
                  explanation: _explanation,
                  onExplained: (text) => setState(() => _explanation = text),
                  conclusion: _conclusion.expression!,
                  useBinary: useBinary,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The result of "Generate proof": valid with its proof, or invalid with
/// the row of truth values that shows it.
class _VerdictCard extends StatelessWidget {
  const _VerdictCard({
    required this.verdict,
    required this.proof,
    required this.explanation,
    required this.onExplained,
    required this.conclusion,
    required this.useBinary,
  });

  final Validity verdict;

  /// The proof of a valid argument, if one was found.
  final Proof? proof;

  /// Claude's explanation of [proof], if there is one yet, and what to do
  /// with a new one.
  final String? explanation;
  final ValueChanged<String> onExplained;

  /// What the argument set out to prove.
  final Expression conclusion;

  /// Show truth values as 1/0 (the app setting).
  final bool useBinary;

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
              : 'The conclusion follows from the premises, but no proof '
                    'was found within the search limits. You can raise them '
                    'in Settings.',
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
                Text(title, style: theme.textTheme.titleMedium),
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
