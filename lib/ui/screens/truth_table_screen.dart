import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../logic/truth_table.dart';
import '../models/app_settings.dart';
import '../models/notifier_scope.dart';
import '../models/proposition_input.dart';
import '../models/saved_item.dart';
import '../models/saved_table.dart';
import '../models/table_library.dart';
import '../theme/truth_colors.dart';
import '../utils/text_editing.dart';
import '../widgets/proposition_field.dart';
import '../widgets/scrollbar_view.dart';
import '../widgets/symbol_toolbar.dart';
import '../widgets/syntax_help_dialog.dart';
import '../widgets/truth_table_view.dart';

/// The editor: the user enters propositions and sees their truth table,
/// names it, and saves it to the [TableLibrary].
///
/// Each proposition lives in its own [PropositionField]. The table is rebuilt
/// live on every keystroke from every proposition that currently parses;
/// invalid ones show their error under their own field and are left out.
///
/// Leaving with unsaved changes asks whether to save or discard them.
class TruthTableScreen extends StatefulWidget {
  /// Opens [table] for editing, or a blank new table if it is null.
  const TruthTableScreen({super.key, this.table});

  final SavedTable? table;

  @override
  State<TruthTableScreen> createState() => _TruthTableScreenState();
}

/// What a save stores, used to tell whether there are unsaved changes.
typedef _Content = ({String name, List<String> propositions, bool showSteps});

/// The user's answer when leaving with unsaved changes.
enum _LeaveChoice { save, discard }

class _TruthTableScreenState extends State<TruthTableScreen> {
  final List<PropositionInput> _inputs = [];

  /// Same id as the opened table, or a new one; saving again updates it.
  late final String _id = widget.table?.id ?? SavedItem.newId();

  late final _nameController = TextEditingController(text: widget.table?.name);

  /// The content as last saved (or as opened), to detect unsaved changes.
  late _Content _savedContent;

  /// The proposition the symbol buttons insert into: the one most recently
  /// focused. It stays set after focus leaves, so a button tap still knows
  /// where to go.
  PropositionInput? _active;

  /// Show a column for every intermediate sub-expression.
  bool _showSteps = true;

  TruthTable? _table;

  /// Error that applies to the whole table (e.g. too many variables).
  String? _tableError;

  @override
  void initState() {
    super.initState();
    final table = widget.table;
    _showSteps = table?.showSteps ?? true;
    final texts = table?.propositions ?? const [];
    for (final text in texts.isEmpty ? const [''] : texts) {
      _addInput(text: text, focus: false);
    }
    _savedContent = _content;
  }

  @override
  void dispose() {
    for (final input in _inputs) {
      input.dispose();
    }
    _nameController.dispose();
    super.dispose();
  }

  _Content get _content => (
    name: _nameController.text.trim(),
    propositions: [for (final input in _inputs) input.controller.text],
    showSteps: _showSteps,
  );

  bool get _hasUnsavedChanges {
    final now = _content;
    return now.name != _savedContent.name ||
        now.showSteps != _savedContent.showSteps ||
        !listEquals(now.propositions, _savedContent.propositions);
  }

  /// Saves the table under its name ("Untitled" if left blank) and
  /// timestamps it.
  void _save() {
    if (_nameController.text.trim().isEmpty) _nameController.text = 'Untitled';
    final content = _content;
    NotifierScope.read<TableLibrary>(context).save(
      SavedTable(
        id: _id,
        name: content.name,
        propositions: content.propositions,
        showSteps: content.showSteps,
        lastEdited: DateTime.now(),
      ),
    );
    _savedContent = content;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('Saved "${content.name}"')));
  }

  /// Back arrow / system back: leave at once if everything is saved,
  /// otherwise ask first.
  Future<void> _leave() async {
    if (_hasUnsavedChanges) {
      final choice = await showDialog<_LeaveChoice>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Unsaved changes'),
          content: const Text('Save this truth table before leaving?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, _LeaveChoice.discard),
              child: const Text('Discard'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, _LeaveChoice.save),
              child: const Text('Save'),
            ),
          ],
        ),
      );
      if (choice == null || !mounted) return; // cancelled
      if (choice == _LeaveChoice.save) _save();
    }
    if (mounted) Navigator.of(context).pop();
  }

  /// Adds a proposition field at [index] (default: the end).
  void _addInput({String text = '', int? index, bool focus = true}) {
    final input = PropositionInput(text);
    input.controller.addListener(() {
      if (input.parseIfChanged()) _rebuildTable();
    });
    input.focusNode.addListener(() {
      if (input.focusNode.hasFocus) _active = input;
    });
    _inputs.insert(index ?? _inputs.length, input);
    _rebuildTable();
    if (focus) {
      // The field only exists after the next frame is built.
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => input.focusNode.requestFocus(),
      );
    }
  }

  /// Removes [input]; the last remaining field is cleared instead.
  void _removeInput(PropositionInput input) {
    if (_inputs.length == 1) {
      input.controller.clear();
      return;
    }
    _inputs.remove(input);
    if (_active == input) _active = null;
    _rebuildTable();
    // Dispose after the frame so the removed TextField is gone first.
    WidgetsBinding.instance.addPostFrameCallback((_) => input.dispose());
  }

  /// Inserts [symbol] into the active proposition (or the last one).
  void _insertSymbol(String symbol) {
    final target = _active ?? _inputs.last;
    target.controller.insertAtSelection(symbol);
    target.focusNode.requestFocus();
  }

  /// Recomputes the table from every proposition that currently parses.
  void _rebuildTable() {
    final propositions = [
      for (final input in _inputs)
        if (input.expression != null) input.expression!,
    ];

    TruthTable? table;
    String? tableError;
    if (propositions.isNotEmpty) {
      try {
        table = TruthTable.build(propositions, showSteps: _showSteps);
      } on ArgumentError catch (e) {
        tableError = e.message.toString();
      }
    }
    setState(() {
      _table = table;
      _tableError = tableError;
    });
  }

  @override
  Widget build(BuildContext context) {
    final useBinary = AppSettings.of(context).useBinary;
    // Every way back (arrow, Android back gesture) goes through _leave.
    return PopScope<void>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        appBar: AppBar(
          // Always the colour Material uses once content scrolls under the
          // bar, so the bar stands apart from the editor even at the top.
          backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
          scrolledUnderElevation: 0,
          leading: BackButton(onPressed: _leave),
          centerTitle: true,
          // The table's name, edited in place.
          title: TextField(
            controller: _nameController,
            textAlign: TextAlign.center,
            textCapitalization: TextCapitalization.sentences,
            style: Theme.of(context).textTheme.titleLarge,
            decoration: InputDecoration(
              hintText: 'Untitled',
              // Faded well below real text so an unnamed table is obvious.
              hintStyle: TextStyle(
                color: Theme.of(context).colorScheme.onSurface
                    .withValues(alpha: 0.35),
              ),
              border: InputBorder.none,
              isDense: true,
            ),
          ),
          actions: [
            IconButton(
              tooltip: 'Syntax help',
              icon: const Icon(Icons.help_outline),
              onPressed: () => showSyntaxHelp(context),
            ),
            TextButton(
              onPressed: _save,
              // The bundled font has no bold file, so Flutter synthesises
              // the bold weight.
              child: const Text(
                'Save',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(width: 4),
          ],
        ),
        // One vertical scroll for the whole page, so any number of
        // propositions and a tall table fit on a phone; the table inside
        // only scrolls sideways.
        body: SafeArea(
          child: ScrollbarView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildPropositionList(),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    FilledButton.tonalIcon(
                      onPressed: _addInput,
                      icon: const Icon(Icons.add),
                      label: const Text('Add proposition'),
                    ),
                    SymbolToolbar(
                      onInsert: _insertSymbol,
                      useBinary: useBinary,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                // T/F vs 1/0 is app-wide, on the Settings screen.
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: FilterChip(
                    label: const Text('Show steps'),
                    selected: _showSteps,
                    onSelected: (value) {
                      _showSteps = value;
                      _rebuildTable();
                    },
                  ),
                ),
                const SizedBox(height: 8),
                _buildResult(useBinary),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// The proposition fields, one under another (the page scrolls).
  Widget _buildPropositionList() {
    return Column(
      spacing: 8,
      children: [
        for (final (i, input) in _inputs.indexed)
          PropositionField(
            // Keyed by the input so state follows the right field on removal.
            key: ObjectKey(input),
            input: input,
            number: i + 1,
            onRemove: () => _removeInput(input),
            // Enter adds a new proposition right below this one.
            onSubmitted: () => _addInput(index: i + 1),
          ),
      ],
    );
  }

  /// Summary chips plus the table itself, or a table-wide error if any.
  /// [useBinary] shows truth values as 1/0 (the app setting).
  Widget _buildResult(bool useBinary) {
    final table = _table;
    if (table == null) {
      // Nothing to show until a proposition parses, unless the table as a
      // whole failed (e.g. too many variables).
      final error = _tableError;
      if (error == null) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Text(
          error,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final column in table.resultColumns)
              Chip(
                // Constants keep their colours and follow the T/F vs 1/0
                // setting.
                label: Text.rich(
                  TruthColors.of(context).highlightConstants(
                    '${column.header}:  ${column.classification.label}',
                    binary: useBinary,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        TruthTableView(table: table, useBinary: useBinary),
      ],
    );
  }
}
