import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../models/app_settings.dart';
import '../models/argument_library.dart';
import '../models/notifier_scope.dart';
import '../models/proposition_input.dart';
import '../models/proposition_list.dart';
import '../models/saved_argument.dart';
import '../models/saved_item.dart';
import '../widgets/editor_scaffold.dart';
import '../widgets/proposition_field.dart';
import '../widgets/proposition_field_list.dart';
import '../widgets/scrollbar_view.dart';
import '../widgets/symbol_toolbar.dart';
import '../widgets/syntax_help_dialog.dart';

/// The Valid Argument Solver editor: the user enters premises and a
/// conclusion, in fields that work like the truth table's propositions.
///
/// The name, Save button and unsaved-changes check come from
/// [EditorScaffold]. The solver that tries to reach the conclusion from
/// the premises is not built yet.
class ArgumentScreen extends StatefulWidget {
  /// Opens [argument] for editing, or a blank new one if it is null.
  const ArgumentScreen({super.key, this.argument});

  final SavedArgument? argument;

  @override
  State<ArgumentScreen> createState() => _ArgumentScreenState();
}

/// What a save stores besides the name, used to tell whether there are
/// unsaved changes.
typedef _Content = ({List<String> premises, String conclusion});

class _ArgumentScreenState extends State<ArgumentScreen> {
  /// Same id as the opened argument, or a new one; saving again updates it.
  late final String _id = widget.argument?.id ?? SavedItem.newId();

  late final PropositionList _premises;
  late final PropositionInput _conclusion;

  /// The content as last saved (or as opened), to detect unsaved changes.
  late _Content _savedContent;

  @override
  void initState() {
    super.initState();
    final argument = widget.argument;
    _premises = PropositionList(
      onChanged: () => setState(() {}),
      texts: argument?.premises ?? const [],
    );
    // Tracked by the premise list too, so parse errors show as they are
    // typed and the symbol buttons can type into it.
    _conclusion = PropositionInput(argument?.conclusion ?? '');
    _premises.track(_conclusion);
    _savedContent = _content;
  }

  @override
  void dispose() {
    _premises.dispose();
    _conclusion.dispose();
    super.dispose();
  }

  _Content get _content =>
      (premises: _premises.texts, conclusion: _conclusion.controller.text);

  bool _hasUnsavedContent() {
    final now = _content;
    return now.conclusion != _savedContent.conclusion ||
        !listEquals(now.premises, _savedContent.premises);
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
        lastEdited: DateTime.now(),
      ),
    );
    _savedContent = content;
  }

  @override
  Widget build(BuildContext context) {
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
                  useBinary: AppSettings.of(context).useBinary,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
