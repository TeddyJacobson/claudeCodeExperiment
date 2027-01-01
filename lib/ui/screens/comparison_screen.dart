import 'package:flutter/material.dart';

import '../../ai/claude_client.dart';
import '../../ai/comparison.dart';
import '../models/api_key_store.dart';
import '../models/notifier_scope.dart';
import '../theme/truth_colors.dart';
import '../utils/format_count.dart';
import '../widgets/ruled_table.dart';
import '../widgets/run_button.dart';
import '../widgets/scrollbar_view.dart';

/// Has the app's solver and Claude prove the same arguments, one at a time, and
/// shows how long each took, whether its proof was correct, and how long it
/// was.
///
/// Starts only on a tap, since it costs the user API credit.
class ComparisonScreen extends StatefulWidget {
  const ComparisonScreen({super.key});

  @override
  State<ComparisonScreen> createState() => _ComparisonScreenState();
}

class _ComparisonScreenState extends State<ComparisonScreen> {
  final List<Attempt> _solver = [];
  final List<Attempt> _claude = [];

  /// The connection in use while running; null when not.
  ClaudeClient? _asking;

  /// Why the last run stopped early.
  String? _error;

  @override
  void dispose() {
    _asking?.close();
    super.dispose();
  }

  Future<void> _run() async {
    final apiKey = NotifierScope.read<ApiKeyStore>(context).key;
    if (apiKey == null) return;
    final claude = ClaudeClient(apiKey);
    setState(() {
      _asking = claude;
      _error = null;
      _solver.clear();
      _claude.clear();
    });
    String? error;
    try {
      // One at a time, so neither method slows the other down.
      for (final argument in comparisonArguments) {
        final solver = attemptWithSolver(argument);
        setState(() => _solver.add(solver));
        final attempt = await attemptWithClaude(claude, argument);
        if (!mounted) return;
        setState(() => _claude.add(attempt));
      }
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
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final count = comparisonArguments.length;
    final done = _claude.length == count;
    return Scaffold(
      appBar: AppBar(title: const Text('Solver vs Claude')),
      // Keeps the end of the page clear of the phone's navigation bar.
      body: SafeArea(
        child: ScrollbarView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Both methods prove the same $count arguments, from easy to '
                "hard, and every step is checked against the rules. Claude's "
                'time includes the trip over the internet.',
              ),
              const SizedBox(height: 8),
              Text(
                'This sends Claude $count requests, which use your API credit, '
                'and can take a minute or more.',
              ),
              const SizedBox(height: 16),
              RunButton(
                label: _asking != null
                    ? 'Asking Claude (${_claude.length + 1} of $count)...'
                    : _solver.isEmpty
                    ? 'Start comparison'
                    : 'Run again',
                busy: _asking != null,
                onPressed: _run,
              ),
              if (_error case final error?)
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Text(
                    'Stopped early: $error',
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ),
              if (_solver.isNotEmpty) ...[
                const SizedBox(height: 16),
                RuledTable(
                  headers: const ['Argument', 'Solver', 'Claude'],
                  columnWidths: const {0: FlexColumnWidth(1.6)},
                  rows: [
                    for (final (i, solver) in _solver.indexed)
                      [
                        Text('${i + 1}. ${comparisonArguments[i]}'),
                        _AttemptCell(solver),
                        if (i < _claude.length)
                          _AttemptCell(_claude[i])
                        else
                          Text(_asking != null ? '...' : '–'),
                      ],
                  ],
                ),
              ],
              if (done) ...[const SizedBox(height: 24), ..._stats(theme)],
            ],
          ),
        ),
      ),
    );
  }

  /// The totals and proof lengths once every argument is done.
  List<Widget> _stats(ThemeData theme) {
    Duration total(List<Attempt> attempts) =>
        attempts.fold(Duration.zero, (sum, attempt) => sum + attempt.time);
    List<Widget> row(String name, String Function(List<Attempt>) stat) => [
      Text(name),
      Text(stat(_solver)),
      Text(stat(_claude)),
    ];

    final solver = total(_solver).inMicroseconds;
    final claude = total(_claude).inMicroseconds;
    // Which was faster is measured, not assumed.
    final (faster, ratio) = solver <= claude
        ? ('Solver', claude / (solver == 0 ? 1 : solver))
        : ('Claude', solver / (claude == 0 ? 1 : claude));
    return [
      Text(
        '$faster was about ${formatRatio(ratio)} times faster',
        style: theme.textTheme.titleMedium,
      ),
      const SizedBox(height: 8),
      RuledTable(
        headers: const ['Overall', 'Solver', 'Claude'],
        columnWidths: const {0: FlexColumnWidth(1.6)},
        rows: [
          row('Correct proofs', (attempts) {
            final correct = attempts.where((attempt) => attempt.correct).length;
            return '$correct of ${attempts.length}';
          }),
          row(
            'Average time',
            (attempts) => formatTime(total(attempts) ~/ attempts.length),
          ),
          for (var i = 0; i < comparisonArguments.length; i++)
            row(
              'Length of proof ${i + 1}',
              (attempts) => switch (attempts[i].steps) {
                null => '–',
                1 => '1 step',
                final steps => '$steps steps',
              },
            ),
        ],
      ),
      const SizedBox(height: 8),
      Text('Lengths include the premises.', style: theme.textTheme.bodySmall),
    ];
  }
}

/// "0.42 ms", "31 ms", or "6.2 s".
String formatTime(Duration time) {
  final ms = time.inMicroseconds / 1000;
  if (ms >= 1000) return '${(ms / 1000).toStringAsFixed(1)} s';
  return '${ms.toStringAsFixed(ms < 10 ? 1 : 0)} ms';
}

/// To the nearest whole number: "35", "1,234". Below 10 it keeps a decimal,
/// since "1 times faster" would hide the difference: "1.4".
String formatRatio(double ratio) =>
    ratio < 9.95 ? ratio.toStringAsFixed(1) : formatCount(ratio.round());

/// A time, with a tick or cross for whether the proof was correct.
class _AttemptCell extends StatelessWidget {
  const _AttemptCell(this.attempt);

  final Attempt attempt;

  @override
  Widget build(BuildContext context) {
    final colors = TruthColors.of(context);
    return Wrap(
      spacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Icon(
          attempt.correct ? Icons.check : Icons.close,
          size: 18,
          color: attempt.correct ? colors.trueColor : colors.falseColor,
          semanticLabel: attempt.correct ? 'Correct' : 'Incorrect',
        ),
        Text(formatTime(attempt.time)),
      ],
    );
  }
}
