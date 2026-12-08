import 'package:flutter/material.dart';

import '../../logic/parse_exception.dart';
import '../../logic/parser.dart';
import '../../logic/truth_table.dart';
import '../widgets/proposition_editor.dart';
import '../widgets/syntax_help_dialog.dart';
import '../widgets/truth_table_view.dart';

/// Screen where the user types propositions and sees their truth table.
///
/// The table is rebuilt live on every keystroke; if the input does not parse,
/// the last error is shown under the editor instead.
class TruthTableScreen extends StatefulWidget {
  const TruthTableScreen({super.key});

  @override
  State<TruthTableScreen> createState() => _TruthTableScreenState();
}

class _TruthTableScreenState extends State<TruthTableScreen> {
  final _controller = TextEditingController(text: 'p -> q');

  /// Show a column for every intermediate sub-expression.
  bool _showSteps = true;

  /// Display values as 1/0 instead of T/F.
  bool _useBinary = false;

  TruthTable? _table;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_rebuildTable);
    _rebuildTable();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Parses the editor contents and recomputes [_table] / [_error].
  void _rebuildTable() {
    TruthTable? table;
    String? error;
    try {
      final propositions = parsePropositions(_controller.text);
      if (propositions.isNotEmpty) {
        table = TruthTable.build(propositions, showSteps: _showSteps);
      }
    } on ParseException catch (e) {
      error = e.toString();
    } on ArgumentError catch (e) {
      error = e.message.toString();
    }
    setState(() {
      _table = table;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Truth Table'),
        actions: [
          IconButton(
            tooltip: 'Syntax help',
            icon: const Icon(Icons.help_outline),
            onPressed: () => showSyntaxHelp(context),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PropositionEditor(controller: _controller, errorText: _error),
              const SizedBox(height: 8),
              _buildOptions(),
              const SizedBox(height: 8),
              Expanded(child: _buildResult()),
            ],
          ),
        ),
      ),
    );
  }

  /// Toggles for intermediate columns and T/F vs 1/0 display.
  Widget _buildOptions() {
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        FilterChip(
          label: const Text('Show steps'),
          selected: _showSteps,
          onSelected: (value) {
            _showSteps = value;
            _rebuildTable();
          },
        ),
        SegmentedButton<bool>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: false, label: Text('T / F')),
            ButtonSegment(value: true, label: Text('1 / 0')),
          ],
          selected: {_useBinary},
          onSelectionChanged: (s) => setState(() => _useBinary = s.first),
        ),
      ],
    );
  }

  /// Summary chips plus the table itself, or a hint when there is nothing.
  Widget _buildResult() {
    final table = _table;
    if (table == null) {
      return Center(
        child: Text(
          _error == null ? 'Enter a proposition above.' : '',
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
              Chip(label: Text('${column.header}:  '
                  '${column.classification.label}')),
          ],
        ),
        const SizedBox(height: 8),
        Expanded(child: TruthTableView(table: table, useBinary: _useBinary)),
      ],
    );
  }
}
