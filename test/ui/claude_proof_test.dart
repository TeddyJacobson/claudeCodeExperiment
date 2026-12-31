import 'dart:async';

import 'package:discrete_math_solver/logic/parser.dart';
import 'package:discrete_math_solver/logic/proof.dart';
import 'package:discrete_math_solver/logic/proof_search.dart';
import 'package:discrete_math_solver/main.dart';
import 'package:discrete_math_solver/ui/models/api_key_store.dart';
import 'package:discrete_math_solver/ui/models/app_settings.dart';
import 'package:discrete_math_solver/ui/models/argument_library.dart';
import 'package:discrete_math_solver/ui/models/saved_argument.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../ai/claude_client_test.dart' show fakeClaude, json;
import '../ai/proof_writer_test.dart' show proofReply;
import 'helpers.dart';

const _note = 'Deduced by Claude, which can make mistakes.';

/// Not a rule use the search would make, so it is recognisably Claude's.
final _wrongProof = proofReply([
  ('q', 'Simplification', [2]),
]);

SavedArgument _argument(String id, {Proof? proof}) => SavedArgument(
  id: id,
  name: 'Argument $id',
  premises: const ['p -> q', 'p'],
  conclusion: 'q',
  proof: proof,
  explanation: proof == null ? null : 'Because.',
  lastEdited: DateTime(2026, 12),
);

void main() {
  late AppSettings settings;
  late ArgumentLibrary library;

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text));
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  Future<void> start(
    WidgetTester tester,
    List<SavedArgument> arguments, {
    String? key = 'sk-ant-test',
  }) async {
    usePhoneScreen(tester);
    settings = AppSettings(aiEnabled: true, claudeProofs: true);
    library = ArgumentLibrary(arguments);
    final store = ApiKeyStore(key: key);
    addTearDown(settings.dispose);
    addTearDown(library.dispose);
    addTearDown(store.dispose);
    await tester.pumpWidget(
      DiscreteMathApp(settings: settings, apiKey: store, arguments: library),
    );
  }

  Future<void> openEditor(WidgetTester tester) async {
    await tap(tester, 'Direct Proof');
    await tap(tester, 'Argument a');
  }

  testWidgets('Claude\'s proof is shown like any other, saved and reopened', (
    tester,
  ) async {
    fakeClaude((_) async => _wrongProof);
    await start(tester, [_argument('a')]);
    await openEditor(tester);
    await tap(tester, 'Generate proof');
    expect(find.text('Valid argument'), findsOneWidget);
    expect(find.text('Justification'), findsOneWidget);
    expect(find.text('2, Simplification'), findsOneWidget);
    expect(find.text(_note), findsOneWidget);
    expect(tester.takeException(), isNull); // fits on a phone
    await tap(tester, 'Save');
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    // Switching back to hMax keeps it, until a new proof is generated.
    settings.claudeProofs = false;
    await tap(tester, 'Argument a');
    expect(find.text(_note), findsOneWidget);
    await tap(tester, 'Generate proof');
    expect(find.text('1, 2, Modus ponens'), findsOneWidget);
    expect(find.text(_note), findsNothing);
  });

  testWidgets('Claude is asked only about valid arguments, with a key', (
    tester,
  ) async {
    var asked = 0;
    fakeClaude((_) async {
      asked++;
      return _wrongProof;
    });
    await start(tester, [_argument('a')]);
    await openEditor(tester);
    await tester.enterText(propositionFields.last, 'r');
    await tester.pumpAndSettle();
    await tap(tester, 'Generate proof');
    expect(find.text('Invalid argument'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());

    await start(tester, [_argument('a')], key: null);
    await openEditor(tester);
    await tap(tester, 'Generate proof');
    expect(find.text('1, 2, Modus ponens'), findsOneWidget);
    expect(asked, 0);
  });

  testWidgets('a failure keeps the old proof; editing drops a late answer', (
    tester,
  ) async {
    var reply = Completer<http.Response>();
    fakeClaude((_) => reply.future);
    final old = findProof([
      parseProposition('p -> q'),
      parseProposition('p'),
    ], parseProposition('q'));
    await start(tester, [_argument('a', proof: old)]);
    await openEditor(tester);

    Future<void> generate() async {
      await tester.ensureVisible(find.text('Generate proof'));
      await tester.tap(find.text('Generate proof'));
      await tester.pump();
      expect(find.text('Asking Claude...'), findsOneWidget);
    }

    await generate();
    reply.complete(json({'error': <String, String>{}}, 529));
    await tester.pumpAndSettle();
    expect(find.textContaining('Claude is busy'), findsOneWidget);
    expect(find.text('1, 2, Modus ponens'), findsOneWidget);

    reply = Completer();
    await generate();
    await tester.enterText(propositionFields.last, 'q || r');
    await tester.pump();
    expect(find.text('Generate proof'), findsOneWidget);
    reply.complete(_wrongProof);
    await tester.pumpAndSettle();
    expect(find.text('Valid argument'), findsNothing);
  });

  testWidgets(
    'turning Gen AI off removes only Claude\'s proofs, after asking',
    (tester) async {
      final premises = [parseProposition('p -> q'), parseProposition('p')];
      final found = findProof(premises, parseProposition('q'))!;
      await start(tester, [
        _argument('a', proof: Proof(found.steps, byClaude: true)),
        _argument('b', proof: found),
      ]);
      await tap(tester, 'Settings');
      await tap(tester, 'hMax');
      expect(settings.proveWithClaude, isFalse);
      expect(library.provedByClaude, hasLength(1));

      await tap(tester, 'Gen AI features');
      await tap(tester, 'Cancel');
      expect(settings.aiEnabled, isTrue);
      expect(library.provedByClaude, hasLength(1));

      await tap(tester, 'Gen AI features');
      await tap(tester, 'Turn off');
      expect(settings.aiEnabled, isFalse);
      final [a, b] = library.items..sort((x, y) => x.id.compareTo(y.id));
      expect(a.proof, isNull);
      expect(a.explanation, isNull);
      expect(a.premises, ['p -> q', 'p']);
      expect(a.lastEdited, DateTime(2026, 12));
      expect(b.proof, isNotNull);

      // Nothing left to lose, so no question.
      await tap(tester, 'Gen AI features');
      await tap(tester, 'Gen AI features');
      expect(settings.aiEnabled, isFalse);
    },
  );

  test('a saved proof remembers that Claude wrote it', () {
    for (final byClaude in [true, false]) {
      final proof = Proof([
        ProofStep(parseProposition('p'), 'Premise'),
      ], byClaude: byClaude);
      final json = _argument('a', proof: proof).toJson();
      expect(SavedArgument.fromJson(json).proof!.byClaude, byClaude);
    }
  });
}
