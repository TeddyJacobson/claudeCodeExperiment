import 'dart:convert';

import 'package:discrete_math_solver/ai/comparison.dart';
import 'package:discrete_math_solver/logic/proof_search.dart';
import 'package:discrete_math_solver/logic/validity.dart';
import 'package:discrete_math_solver/main.dart';
import 'package:discrete_math_solver/ui/models/api_key_store.dart';
import 'package:discrete_math_solver/ui/models/app_settings.dart';
import 'package:discrete_math_solver/ui/screens/comparison_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../ai/claude_client_test.dart' show fakeClaude, json;
import '../ai/proof_writer_test.dart' show proofReply;
import 'helpers.dart';

/// Claude's reply giving hMax's own (correct) proof of the argument asked
/// about in [request].
http.Response _correctReply(http.Request request) {
  final prompt = (jsonDecode(request.body) as Map)['messages'][0]['content'];
  final argument = comparisonArguments.singleWhere(
    (a) =>
        '$prompt'.endsWith('Conclusion: ${a.conclusion}') &&
        a.premises.every((p) => '$prompt'.contains('. $p\n')),
  );
  final proof = findProof(argument.premises, argument.conclusion)!;
  return proofReply([
    for (final step in proof.steps)
      if (step.from.isNotEmpty) ('${step.line}', step.rule, step.from),
  ]);
}

void main() {
  test('every compared argument is valid', () {
    for (final argument in comparisonArguments) {
      expect(
        checkValidity(argument.premises, argument.conclusion),
        isA<Valid>(),
        reason: '$argument',
      );
    }
  });

  test('times and ratios are short and readable', () {
    expect(formatTime(const Duration(microseconds: 420)), '0.4 ms');
    expect(formatTime(const Duration(microseconds: 31400)), '31 ms');
    expect(formatTime(const Duration(milliseconds: 6230)), '6.2 s');
    expect(formatRatio(1.42), '1.4');
    expect(formatRatio(35.2), '35');
    expect(formatRatio(9.97), '10');
    expect(formatRatio(346.6), '347');
    expect(formatRatio(1234.2), '1,234');
  });

  Future<void> open(WidgetTester tester, {String? key = 'sk-ant-test'}) async {
    usePhoneScreen(tester);
    final settings = AppSettings(aiEnabled: true);
    final store = ApiKeyStore(key: key);
    addTearDown(settings.dispose);
    addTearDown(store.dispose);
    await tester.pumpWidget(DiscreteMathApp(settings: settings, apiKey: store));
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Compare hMax and Claude'));
    await tester.tap(find.text('Compare hMax and Claude'));
    await tester.pumpAndSettle();
  }

  testWidgets('scores both methods on every argument', (tester) async {
    var asked = 0;
    fakeClaude((request) async {
      asked++;
      // One wrong proof and one unusable answer; the rest are right.
      if (asked == 1) {
        return proofReply([
          ('r', 'Simplification', [1]),
        ]);
      }
      if (asked == 2) return proofReply([]);
      return _correctReply(request);
    });
    await open(tester);
    expect(asked, 0); // nothing is spent until the user says so
    await tester.tap(find.text('Start comparison'));
    await tester.pumpAndSettle();
    expect(asked, 5);
    expect(find.text('5 of 5'), findsOneWidget); // hMax
    expect(find.text('3 of 5'), findsOneWidget); // Claude
    // The stats come after the table of arguments.
    expect(
      tester.getTopLeft(find.textContaining('times faster')).dy,
      greaterThan(
        tester
            .getTopLeft(find.textContaining('${comparisonArguments.last}'))
            .dy,
      ),
    );
    // Claude's wrong proof (3 premises and 1 step) has a length; its
    // unusable answer has none. Its other proofs are copies of hMax's.
    expect(find.text('4 steps'), findsOneWidget);
    expect(find.text('–'), findsOneWidget);
    for (final argument in comparisonArguments.skip(2)) {
      final proof = findProof(argument.premises, argument.conclusion)!;
      expect(find.text('${proof.steps.length} steps'), findsAtLeast(2));
    }
    expect(find.byIcon(Icons.close), findsNWidgets(2));
    expect(tester.takeException(), isNull); // fits on a phone
  });

  testWidgets("the page ends above the phone's navigation bar", (tester) async {
    fakeClaude((request) async => _correctReply(request));
    await open(tester);
    const barHeight = 48.0;
    tester.view.padding = const FakeViewPadding(bottom: barHeight);
    await tester.tap(find.text('Start comparison'));
    await tester.pumpAndSettle();
    final note = find.text('Lengths include the premises.');
    await tester.drag(
      find.byType(SingleChildScrollView).last,
      const Offset(0, -2000),
    );
    await tester.pumpAndSettle();
    expect(
      tester.getBottomLeft(note).dy,
      lessThanOrEqualTo(phoneSize.height - barHeight - 16),
    );
  });

  testWidgets('stops, rather than scoring, when Claude is unreachable', (
    tester,
  ) async {
    var asked = 0;
    fakeClaude((_) async {
      asked++;
      return json({'error': <String, String>{}}, 401);
    });
    await open(tester);
    await tester.tap(find.text('Start comparison'));
    await tester.pumpAndSettle();
    expect(asked, 1);
    expect(find.textContaining('Stopped early'), findsOneWidget);
    expect(find.text('Correct proofs'), findsNothing);
    expect(find.text('Run again'), findsOneWidget);
  });

  testWidgets('needs an API key', (tester) async {
    await open(tester, key: null);
    expect(find.byType(ComparisonScreen), findsNothing);
  });
}
