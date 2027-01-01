import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../logic/truth_table.dart';
import '../models/app_settings.dart';
import '../models/notifier_scope.dart';
import '../models/proposition_list.dart';
import '../models/saved_item.dart';
import '../models/saved_table.dart';
import '../models/table_library.dart';
import '../theme/truth_colors.dart';
import '../widgets/editor_scaffold.dart';
import '../widgets/proposition_field_list.dart';
import '../widgets/scrollbar_view.dart';
import '../widgets/symbol_toolbar.dart';
import '../widgets/syntax_help_dialog.dart';
import '../widgets/truth_table_view.dart';

/// The editor: the user enters propositions and sees their truth table,
/// names it, and saves it to the [TableLibrary].
///
/// Each proposition lives in its own field ([PropositionFieldList]). The
/// table is rebuilt live on every keystroke from every proposition that
/// currently parses; invalid ones show their error under their own field and
/// are left out.
///
/// The name, Save button, and unsaved-changes check come from
/// [EditorScaffold].
class TruthTableScreen extends StatefulWidget {
  /// Opens [table] for editing, or a blank new table if it is null.
  const TruthTableScreen({super.key, this.table});

  final SavedTable? table;

  @override
  State<TruthTableScreen> createState() => _TruthTableScreenState();
}

/// What a save stores besides the name, used to tell whether there are
/// unsaved changes.
typedef _Content = ({List<String> propositions, bool showSteps});

class _TruthTableScreenState extends State<TruthTableScreen> {
  late final PropositionList _propositions;

  /// Same id as the opened table, or a new one; saving again updates it.
  late final String _id = widget.table?.id ?? SavedItem.newId();

  /// The content as last saved (or as opened), to detect unsaved changes.
  late _Content _savedContent;

  /// Show a column for every intermediate sub-expression.
  late bool _showSteps;

  TruthTable? _table;

  /// Error that applies to the whole table (e.g. too many variables).
  String? _tableError;

  @override
  void initState() {
    super.initState();
    final table = widget.table;
    _showSteps = table?.showSteps ?? true;
    _propositions = PropositionList(
      onChanged: _rebuildTable,
      texts: table?.propositions ?? const [],
    );
    _rebuildTable();
    _savedContent = _content;
  }

  @override
  void dispose() {
    _propositions.dispose();
    super.dispose();
  }

  _Content get _content =>
      (propositions: _propositions.texts, showSteps: _showSteps);

  bool _hasUnsavedContent() {
    final now = _content;
    return now.showSteps != _savedContent.showSteps ||
        !listEquals(now.propositions, _savedContent.propositions);
  }

  /// Saves the table under [name] and timestamps it.
  void _save(String name) {
    final content = _content;
    NotifierScope.read<TableLibrary>(context).save(
      SavedTable(
        id: _id,
        name: name,
        propositions: content.propositions,
        showSteps: content.showSteps,
        lastEdited: DateTime.now(),
      ),
    );
    _savedContent = content;
  }

  /// Recomputes the table from every proposition that currently parses.
  void _rebuildTable() {
    final propositions = _propositions.expressions;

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
    return EditorScaffold(
      initialName: widget.table?.name,
      hasUnsavedContent: _hasUnsavedContent,
      onSave: _save,
      actions: [
        IconButton(
          tooltip: 'Syntax help',
          icon: const Icon(Icons.help_outline),
          onPressed: () => showSyntaxHelp(
            context,
            intro:
                'Variables are names like p, q, r, or p1. '
                'Use "Add proposition" (or press Enter) to compare several '
                'propositions in one table.',
          ),
        ),
      ],
      // One vertical scroll for the whole page, so any number of
      // propositions and a tall table fit on a phone; the table inside
      // only scrolls sideways.
      body: ScrollbarView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PropositionFieldList(list: _propositions, label: 'Proposition'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                FilledButton.tonalIcon(
                  onPressed: _propositions.add,
                  icon: const Icon(Icons.add),
                  label: const Text('Add proposition'),
                ),
                SymbolToolbar(
                  onInsert: _propositions.insertSymbol,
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
    );
  }

  /// The result labels plus the table itself, or a table-wide error if any.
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
              _ResultLabel(
                // Constants keep their colours and follow the T/F vs 1/0
                // setting.
                TruthColors.of(context).highlightConstants(
                  '${column.header}:  ${column.classification.label}',
                  binary: useBinary,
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

/// Looks like a [Chip], but wraps long text. A chip would cut it off, which
/// hides the classification at the end.
class _ResultLabel extends StatelessWidget {
  const _ResultLabel(this.text);

  final InlineSpan text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 5),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        border: Border.all(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text.rich(
        text,
        style: theme.textTheme.labelLarge?.copyWith(
          color: colors.onSurfaceVariant,
        ),
      ),
    );
  }
}
