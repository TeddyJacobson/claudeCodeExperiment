import 'package:discrete_math_solver/logic/parser.dart';
import 'package:discrete_math_solver/logic/proof.dart';
import 'package:discrete_math_solver/logic/proof_search.dart';
import 'package:discrete_math_solver/logic/rules.dart';
import 'package:discrete_math_solver/main.dart';
import 'package:discrete_math_solver/ui/models/argument_library.dart';
import 'package:discrete_math_solver/ui/models/saved_argument.dart';
import 'package:discrete_math_solver/ui/widgets/proposition_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

/// The argument-name field in the editor's app bar.
Finder get nameField =>
    find.descendant(of: find.byType(AppBar), matching: find.byType(TextField));

/// The text field labelled [label] ("Premise 1", "Conclusion"...).
Finder field(String label) => find.descendant(
  of: find.ancestor(
    of: find.text(label),
    matching: find.byType(PropositionField),
  ),
  matching: find.byType(TextField),
);

String textOf(WidgetTester tester, String label) =>
    tester.widget<TextField>(field(label)).controller!.text;

Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  late ArgumentLibrary arguments;

  setUp(() => arguments = ArgumentLibrary());
  tearDown(() => arguments.dispose());

  /// Starts the app on the Direct Proof tab.
  Future<void> openTab(WidgetTester tester) async {
    await tester.pumpWidget(DiscreteMathApp(arguments: arguments));
    await tapAndSettle(tester, find.text('Direct Proof'));
  }

  testWidgets('Create new opens the editor; saving lists it', (tester) async {
    usePhoneScreen(tester);
    await openTab(tester);
    expect(find.text('Direct Proof Solver'), findsOneWidget);
    expect(tester.takeException(), isNull); // three tabs fit on a phone

    await tapAndSettle(tester, find.text('Create new'));
    expect(find.byType(BackButton), findsOneWidget);
    // One blank premise, then the conclusion right under it, then the
    // Add premise button.
    double top(Finder f) => tester.getTopLeft(f).dy;
    expect(top(find.text('Premise 1')), lessThan(top(find.text('Conclusion'))));
    expect(
      top(find.text('Conclusion')),
      lessThan(top(find.text('Add premise'))),
    );

    await tester.enterText(field('Premise 1'), 'p -> q');
    await tapAndSettle(tester, find.text('Add premise'));
    await tester.enterText(field('Premise 2'), 'p');
    await tester.enterText(field('Conclusion'), 'q');
    // Premise 2 went in above the conclusion.
    expect(top(find.text('Premise 2')), lessThan(top(find.text('Conclusion'))));
    await tester.enterText(nameField, 'Modus ponens');
    await tapAndSettle(tester, find.text('Save'));
    final saved = arguments.items.single;
    expect(saved.name, 'Modus ponens');
    expect(saved.premises, ['p -> q', 'p']);
    expect(saved.conclusion, 'q');
    expect(tester.takeException(), isNull); // fits on a phone

    // Saved, so back needs no confirmation; the list shows it.
    await tapAndSettle(tester, find.byType(BackButton));
    expect(find.text('Modus ponens'), findsOneWidget);
    expect(find.text('Last edited Just now'), findsOneWidget);
  });

  testWidgets('a renamed argument asks before leaving unsaved', (tester) async {
    arguments.save(
      SavedArgument(id: 'a', name: 'Old', lastEdited: DateTime.now()),
    );
    await openTab(tester);
    await tapAndSettle(tester, find.text('Old'));
    await tester.enterText(nameField, 'New');
    await tapAndSettle(tester, find.byType(BackButton));
    expect(find.text('Unsaved changes'), findsOneWidget);
    await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Save'));
    expect(arguments.items.single.name, 'New');
    expect(arguments.items.single.id, 'a');
  });

  testWidgets('a saved argument reopens with its premises and conclusion', (
    tester,
  ) async {
    arguments.save(
      SavedArgument(
        id: 'a',
        name: 'Saved',
        premises: const ['p', 'q'],
        conclusion: 'p & q',
        lastEdited: DateTime.now(),
      ),
    );
    await openTab(tester);
    await tapAndSettle(tester, find.text('Saved'));
    expect(textOf(tester, 'Premise 1'), 'p');
    expect(textOf(tester, 'Premise 2'), 'q');
    expect(textOf(tester, 'Conclusion'), 'p & q');

    // Untouched, so back leaves without asking.
    await tapAndSettle(tester, find.byType(BackButton));
    expect(find.text('Unsaved changes'), findsNothing);
    expect(find.text('Direct Proof Solver'), findsOneWidget);
  });

  testWidgets('conclusion: parse errors, symbol buttons and clearing', (
    tester,
  ) async {
    await openTab(tester);
    await tapAndSettle(tester, find.text('Create new'));
    await tester.enterText(field('Conclusion'), 'p &');
    await tester.pump();
    expect(find.textContaining('Column 4'), findsOneWidget);

    // Symbols go into the conclusion when it was focused last.
    await tester.enterText(field('Conclusion'), 'p');
    await tapAndSettle(tester, find.widgetWithText(OutlinedButton, '→'));
    expect(textOf(tester, 'Conclusion'), 'p→');

    await tapAndSettle(tester, find.byTooltip('Clear conclusion'));
    expect(textOf(tester, 'Conclusion'), isEmpty);
    expect(find.textContaining('Column 4'), findsNothing);

    // Unsaved edits ask before leaving.
    await tester.enterText(field('Premise 1'), 'r');
    await tapAndSettle(tester, find.byType(BackButton));
    expect(find.text('Unsaved changes'), findsOneWidget);
  });

  testWidgets('help explains premises and conclusion, with the same '
      'symbol table', (tester) async {
    usePhoneScreen(tester);
    await openTab(tester);
    await tapAndSettle(tester, find.text('Create new'));
    await tapAndSettle(tester, find.byTooltip('Syntax help'));
    expect(
      find.textContaining('Enter what you know as premises'),
      findsOneWidget,
    );
    expect(find.textContaining('compare several'), findsNothing);
    expect(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(Table),
      ),
      findsOneWidget,
    );
    expect(find.text('NAND'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  group('Generate proof', () {
    /// Opens a new argument with [premises] and [conclusion] typed in.
    Future<void> enter(
      WidgetTester tester,
      List<String> premises,
      String conclusion,
    ) async {
      usePhoneScreen(tester);
      await openTab(tester);
      await tapAndSettle(tester, find.text('Create new'));
      for (final (i, premise) in premises.indexed) {
        if (i > 0) await tapAndSettle(tester, find.text('Add premise'));
        await tester.enterText(field('Premise ${i + 1}'), premise);
      }
      await tester.enterText(field('Conclusion'), conclusion);
      await tester.pumpAndSettle();
    }

    Finder button() => find.widgetWithText(FilledButton, 'Generate proof');
    bool enabled(WidgetTester tester) =>
        tester.widget<FilledButton>(button()).onPressed != null;

    testWidgets('a valid argument gets a proof table', (tester) async {
      await enter(tester, ['p -> q', 'p'], 'q');
      await tester.ensureVisible(button());
      await tapAndSettle(tester, button());
      expect(find.text('Valid argument'), findsOneWidget);
      // Step | Statement | Justification, one row per line.
      for (final text in ['Step', 'Statement', 'Justification']) {
        expect(find.text(text), findsOneWidget);
      }
      expect(find.text('Premise'), findsNWidgets(2));
      expect(find.text('1, 2, Modus ponens'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(tester.takeException(), isNull); // fits on a phone

      // Editing the argument clears the old verdict.
      await tester.enterText(field('Conclusion'), 'p');
      await tester.pumpAndSettle();
      expect(find.text('Valid argument'), findsNothing);
    });

    testWidgets('a proof is saved and shown again on reopening', (
      tester,
    ) async {
      await enter(tester, ['p -> q', 'p'], 'q');
      await tapAndSettle(tester, find.text('Save'));
      expect(arguments.items.single.proof, isNull);

      // A new proof counts as a change, so leaving offers to save it.
      await tester.ensureVisible(button());
      await tapAndSettle(tester, button());
      await tapAndSettle(tester, find.byType(BackButton));
      expect(find.text('Unsaved changes'), findsOneWidget);
      await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Save'));

      await tapAndSettle(tester, find.text('Untitled'));
      expect(find.text('Valid argument'), findsOneWidget);
      expect(find.text('1, 2, Modus ponens'), findsOneWidget);

      // Generating the same proof again changes nothing.
      await tester.ensureVisible(button());
      await tapAndSettle(tester, button());
      await tapAndSettle(tester, find.byType(BackButton));
      expect(find.text('Unsaved changes'), findsNothing);

      // Saving after an edit drops the proof, which no longer fits.
      await tapAndSettle(tester, find.text('Untitled'));
      await tester.enterText(field('Conclusion'), 'q || r');
      await tapAndSettle(tester, find.text('Save'));
      expect(arguments.items.single.proof, isNull);
    });

    testWidgets('a saved proof that does not fit is not shown', (tester) async {
      arguments.save(
        SavedArgument(
          id: 'a',
          name: 'Damaged',
          premises: const ['p'],
          conclusion: 'q',
          proof: Proof([
            ProofStep(parseProposition('p'), premiseName),
            ProofStep(parseProposition('q'), 'Simplification', const [1]),
          ]),
          lastEdited: DateTime.now(),
        ),
      );
      await openTab(tester);
      await tapAndSettle(tester, find.text('Damaged'));
      expect(find.text('Valid argument'), findsNothing);
    });

    testWidgets('a longer proof fits on a phone', (tester) async {
      await enter(tester, ['~p & q', 'r -> p', '~r -> s', 's -> t'], 't');
      await tester.ensureVisible(button());
      await tapAndSettle(tester, button());
      expect(find.textContaining('Modus tollens'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('an invalid argument shows a counterexample', (tester) async {
      await enter(tester, ['p -> q', 'q'], 'p');
      await tester.ensureVisible(button());
      await tapAndSettle(tester, button());
      expect(find.text('Invalid argument'), findsOneWidget);
      expect(find.textContaining('p = F, q = T'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('disabled without a conclusion or with an error', (
      tester,
    ) async {
      await enter(tester, ['p'], '');
      expect(enabled(tester), isFalse);
      await tester.enterText(field('Conclusion'), 'p');
      await tester.pump();
      expect(enabled(tester), isTrue);
      await tester.enterText(field('Premise 1'), 'p &');
      await tester.pump();
      expect(enabled(tester), isFalse);
      // A blank premise is simply ignored.
      await tester.enterText(field('Premise 1'), '');
      await tester.pump();
      expect(enabled(tester), isTrue);
    });
  });

  testWidgets('Rules button sits between help and Save and lists every '
      'rule', (tester) async {
    usePhoneScreen(tester);
    await openTab(tester);
    await tapAndSettle(tester, find.text('Create new'));
    double x(Finder f) => tester.getCenter(f).dx;
    expect(
      x(find.byTooltip('Syntax help')),
      lessThan(x(find.byTooltip('Rules'))),
    );
    expect(x(find.byTooltip('Rules')), lessThan(x(find.text('Save'))));

    await tapAndSettle(tester, find.byTooltip('Rules'));
    expect(find.text('Rules of inference'), findsOneWidget);
    expect(find.text('Rules of replacement'), findsOneWidget);
    final names = {
      for (final rule in inferenceRules) rule.name,
      for (final rule in replacementRules) rule.name,
    };
    for (final name in names) {
      // Listed once, even where a rule is stored as two halves.
      expect(find.text(name), findsOneWidget, reason: name);
    }
    expect(find.text('p → q,  p', findRichText: true), findsOneWidget);
    expect(tester.takeException(), isNull); // fits on a phone
  });

  testWidgets('Settings can delete all arguments', (tester) async {
    usePhoneScreen(tester);
    for (final id in ['a', 'b']) {
      arguments.save(
        SavedArgument(id: id, name: id, lastEdited: DateTime.now()),
      );
    }
    await tester.pumpWidget(DiscreteMathApp(arguments: arguments));
    await tapAndSettle(tester, find.byIcon(Icons.settings_outlined));
    expect(find.text('2 saved arguments'), findsOneWidget);
    await tapAndSettle(tester, find.text('Delete all arguments'));
    await tapAndSettle(tester, find.text('Delete all'));
    expect(arguments.items, isEmpty);
    expect(find.text('No saved arguments'), findsOneWidget);
  });

  test('saved arguments come back on the next load', () async {
    SharedPreferences.setMockInitialValues({});
    final proof = findProof([
      parseProposition('p'),
      parseProposition('p -> q'),
    ], parseProposition('q'));
    (await ArgumentLibrary.load()).save(
      SavedArgument(
        id: 'a',
        name: 'Kept',
        premises: const ['p', 'p -> q'],
        conclusion: 'q',
        proof: proof,
        explanation: 'Because.',
        lastEdited: DateTime(2026, 12),
      ),
    );
    final reloaded = (await ArgumentLibrary.load()).items.single;
    expect(reloaded.name, 'Kept');
    expect(reloaded.premises, ['p', 'p -> q']);
    expect(reloaded.conclusion, 'q');
    expect('${reloaded.proof}', '$proof');
    expect(reloaded.explanation, 'Because.');
    expect(reloaded.lastEdited, DateTime(2026, 12));
  });

  test('entries saved by earlier versions, or with a bad proof, load', () {
    final old = SavedArgument.fromJson({
      'id': 'b',
      'name': 'Old',
      'lastEdited': '2026-12-27T00:00:00.000',
    });
    expect(old.premises, isEmpty);
    expect(old.conclusion, isEmpty);
    expect(old.proof, isNull);

    for (final bad in [
      'oops',
      [1],
      [
        {'line': 'p &', 'rule': 'x', 'from': <int>[]},
      ],
    ]) {
      final json = old.toJson()..['proof'] = bad;
      final loaded = SavedArgument.fromJson(json);
      expect(loaded.name, 'Old');
      expect(loaded.proof, isNull);
    }
  });
}
