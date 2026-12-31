import 'package:flutter/material.dart';

import '../../ai/claude_client.dart';
import '../../ai/comparison.dart';
import '../models/api_key_store.dart';
import '../models/notifier_scope.dart';
import '../theme/truth_colors.dart';
import '../widgets/claude_widgets.dart';
import '../widgets/ruled_table.dart';
import '../widgets/scrollbar_view.dart';

/// Has hMax and Claude prove the same arguments, one at a time, and shows
/// how long each took and whether its proof was correct.
///
/// Starts only on a tap, since it costs the user API credit.
class ComparisonScreen extends StatefulWidget {
  const ComparisonScreen({super.key});

  @override
  State<ComparisonScreen> createState() => _ComparisonScreenState();
}

class _ComparisonScreenState extends State<ComparisonScreen> {
  final List<Attempt> _hMax = [];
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
      _hMax.clear();
      _claude.clear();
    });
    String? error;
    try {
      // One at a time, so neither method slows the other down.
      for (final argument in comparisonArguments) {
        final hMax = attemptWithHMax(argument);
        setState(() => _hMax.add(hMax));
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
      appBar: AppBar(title: const Text('hMax vs Claude')),
      body: ScrollbarView(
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
            FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
              onPressed: _asking == null ? _run : null,
              icon: _asking == null
                  ? const Icon(Icons.play_arrow)
                  : const AskingClaudeIcon(),
              label: Text(
                _asking != null
                    ? 'Asking Claude (${_claude.length + 1} of $count)...'
                    : _hMax.isEmpty
                    ? 'Start comparison'
                    : 'Run again',
              ),
            ),
            if (_error case final error?)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Text(
                  'Stopped early: $error',
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
            if (done) ...[const SizedBox(height: 16), _summary(theme)],
            if (_hMax.isNotEmpty) ...[
              const SizedBox(height: 16),
              RuledTable(
                headers: const ['Argument', 'hMax', 'Claude'],
                columnWidths: const {0: FlexColumnWidth(1.6)},
                rows: [
                  for (final (i, hMax) in _hMax.indexed)
                    [
                      Text('${comparisonArguments[i]}'),
                      _AttemptCell(hMax),
                      if (i < _claude.length)
                        _AttemptCell(_claude[i])
                      else
                        Text(_asking != null ? '...' : '–'),
                    ],
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// The totals once every argument is done.
  Widget _summary(ThemeData theme) {
    Duration total(List<Attempt> attempts) =>
        attempts.fold(Duration.zero, (sum, attempt) => sum + attempt.time);
    String line(String name, List<Attempt> attempts) {
      final correct = attempts.where((attempt) => attempt.correct).length;
      return '$name: $correct of ${attempts.length} correct, '
          '${formatTime(total(attempts) ~/ attempts.length)} on average';
    }

    final hMax = total(_hMax).inMicroseconds;
    final claude = total(_claude).inMicroseconds;
    // Which was faster is measured, not assumed.
    final (faster, ratio) = hMax <= claude
        ? ('hMax', claude / (hMax == 0 ? 1 : hMax))
        : ('Claude', hMax / (claude == 0 ? 1 : claude));
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$faster was about ${formatRatio(ratio)} times faster',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(line('hMax', _hMax)),
            Text(line('Claude', _claude)),
          ],
        ),
      ),
    );
  }
}

/// "0.42 ms", "31 ms" or "6.2 s".
String formatTime(Duration time) {
  final ms = time.inMicroseconds / 1000;
  if (ms >= 1000) return '${(ms / 1000).toStringAsFixed(1)} s';
  return '${ms.toStringAsFixed(ms < 10 ? 1 : 0)} ms';
}

/// Two significant figures, since timings vary from run to run: "1.4", "35",
/// "1,200".
String formatRatio(double ratio) {
  if (ratio < 10) return ratio.toStringAsFixed(1);
  var rounded = ratio.round();
  var unit = 1;
  while (rounded ~/ unit >= 100) {
    unit *= 10;
  }
  rounded = (ratio / unit).round() * unit;
  return '$rounded'.replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => ',');
}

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
