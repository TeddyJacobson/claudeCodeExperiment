import 'dart:async';

import 'package:discrete_math_solver/main.dart';
import 'package:discrete_math_solver/ui/models/api_key_store.dart';
import 'package:discrete_math_solver/ui/models/app_settings.dart';
import 'package:discrete_math_solver/ui/models/argument_library.dart';
import 'package:discrete_math_solver/ui/models/saved_argument.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../ai/claude_client_test.dart' show fakeClaude, json;
import 'helpers.dart';

void main() {
  Future<void> tap(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text));
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  /// Opens a saved argument and generates its proof.
  Future<void> generate(
    WidgetTester tester, {
    bool ai = true,
    bool explain = true,
    String? key = 'sk-ant-test',
    ArgumentLibrary? library,
  }) async {
    usePhoneScreen(tester);
    final settings = AppSettings(aiEnabled: ai, explainProofs: explain);
    final store = ApiKeyStore(key: key);
    final arguments =
        library ??
        ArgumentLibrary([
          SavedArgument(
            id: 'a',
            name: 'Mine',
            premises: const ['p -> q', 'p'],
            conclusion: 'q',
            lastEdited: DateTime.now(),
          ),
        ]);
    addTearDown(settings.dispose);
    addTearDown(store.dispose);
    if (library == null) addTearDown(arguments.dispose);
    await tester.pumpWidget(
      DiscreteMathApp(settings: settings, apiKey: store, arguments: arguments),
    );
    await tap(tester, 'Direct Proof');
    await tap(tester, 'Mine');
    await tap(tester, 'Generate proof');
    expect(find.text('1, 2, Modus ponens'), findsOneWidget);
  }

  testWidgets('offered only with AI, the setting and a key', (tester) async {
    for (final (ai, explain, key) in [
      (false, true, 'sk-ant-test'),
      (true, false, 'sk-ant-test'),
      (true, true, null),
    ]) {
      await generate(tester, ai: ai, explain: explain, key: key);
      expect(find.text('Explain proof'), findsNothing);
      await tester.pumpWidget(const SizedBox()); // start over
    }
  });

  testWidgets('asks only on a tap; can retry; editing clears it', (
    tester,
  ) async {
    final replies = [
      json({'error': <String, String>{}}, 401),
      json({
        'stop_reason': 'end_turn',
        'content': [
          {'type': 'text', 'text': 'Step 3: q follows.'},
        ],
      }),
    ];
    var asked = 0;
    fakeClaude((_) async => replies[asked++]);
    await generate(tester);
    expect(asked, 0);

    await tap(tester, 'Explain proof');
    expect(find.textContaining("didn't accept your API key"), findsOneWidget);
    await tap(tester, 'Try again');
    expect(find.text('Step 3: q follows.'), findsOneWidget);
    expect(find.textContaining('can make mistakes'), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
    expect(tester.takeException(), isNull); // fits on a phone

    await tester.enterText(propositionFields.first, 'p -> (q & r)');
    await tester.pumpAndSettle();
    await tap(tester, 'Generate proof');
    expect(find.text('Step 3: q follows.'), findsNothing);
    expect(find.text('Explain proof'), findsOneWidget);
  });

  testWidgets('is saved with the proof and kept while the proof is the same', (
    tester,
  ) async {
    var asked = 0;
    fakeClaude((_) async {
      asked++;
      return json({
        'stop_reason': 'end_turn',
        'content': [
          {'type': 'text', 'text': 'Because.'},
        ],
      });
    });
    final library = ArgumentLibrary([
      SavedArgument(
        id: 'a',
        name: 'Mine',
        premises: const ['p -> q', 'p'],
        conclusion: 'q',
        lastEdited: DateTime.now(),
      ),
    ]);
    await generate(tester, library: library);
    await tap(tester, 'Save');
    // A new explanation counts as a change, so leaving offers to save it.
    await tap(tester, 'Explain proof');
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Unsaved changes'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();
    expect(library.items.single.explanation, 'Because.');

    await tap(tester, 'Mine');
    expect(find.text('Because.'), findsOneWidget);
    // The same proof keeps it, even after an edit that was undone.
    await tap(tester, 'Generate proof');
    expect(find.text('Because.'), findsOneWidget);
    await tester.enterText(propositionFields.at(1), 'p & r');
    await tester.pumpAndSettle();
    expect(find.text('Because.'), findsNothing);
    await tester.enterText(propositionFields.at(1), 'p');
    await tester.pumpAndSettle();
    await tap(tester, 'Generate proof');
    expect(find.text('Because.'), findsOneWidget);
    expect(asked, 1);
    await tester.pumpWidget(const SizedBox());

    // Reading it needs no key, but does need the setting.
    for (final explain in [true, false]) {
      await generate(tester, key: null, explain: explain, library: library);
      expect(find.text('Because.'), explain ? findsOneWidget : findsNothing);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('leaving while Claude is answering is safe', (tester) async {
    final reply = Completer<http.Response>();
    fakeClaude((_) => reply.future);
    await generate(tester);
    await tester.ensureVisible(find.text('Explain proof'));
    await tester.tap(find.text('Explain proof'));
    await tester.pump();
    expect(find.text('Asking Claude...'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    reply.complete(json({'stop_reason': 'end_turn', 'content': <Object>[]}));
    await tester.pump(const Duration(seconds: 91)); // past the time limit
    expect(tester.takeException(), isNull);
  });

  testWidgets('the setting waits for an API key', (tester) async {
    usePhoneScreen(tester);
    final settings = AppSettings(aiEnabled: true);
    final store = ApiKeyStore();
    addTearDown(settings.dispose);
    addTearDown(store.dispose);
    await tester.pumpWidget(DiscreteMathApp(settings: settings, apiKey: store));
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    await tap(tester, 'Explain proofs');
    expect(settings.explainProofs, isFalse);

    await store.save('sk-ant-api03-not-a-real-key-wxyz');
    await tester.pumpAndSettle();
    await tap(tester, 'Explain proofs');
    expect(settings.showExplanations, isTrue);
  });
}
