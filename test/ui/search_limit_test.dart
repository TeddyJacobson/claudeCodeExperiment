import 'dart:async';

import 'package:discrete_math_solver/logic/parser.dart';
import 'package:discrete_math_solver/logic/proof.dart';
import 'package:discrete_math_solver/logic/proof_search.dart';
import 'package:discrete_math_solver/main.dart';
import 'package:discrete_math_solver/ui/models/app_settings.dart';
import 'package:discrete_math_solver/ui/models/argument_library.dart';
import 'package:discrete_math_solver/ui/models/saved_argument.dart';
import 'package:discrete_math_solver/ui/utils/background_search.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

void main() {
  test('a search really can run in the background', () async {
    final premises = [parseProposition('p xor q'), parseProposition('p')];
    final conclusion = parseProposition('~q');
    final (:proof, reason: _) = await searchInBackground(
      premises,
      conclusion,
      defaultSearchLimit,
    );
    expect(checkProof(proof!, premises, conclusion), isTrue);
  });

  test('the limit is saved; an unknown stored value falls back', () async {
    SharedPreferences.setMockInitialValues({});
    (await AppSettings.load()).searchLimit = 20000;
    expect((await AppSettings.load()).searchLimit, 20000);

    SharedPreferences.setMockInitialValues({'search_formulas': -3});
    expect((await AppSettings.load()).searchLimit, defaultSearchLimit);
  });

  testWidgets('Settings: change the limit, then reset it', (tester) async {
    usePhoneScreen(tester);
    final settings = AppSettings();
    addTearDown(settings.dispose);
    await tester.pumpWidget(DiscreteMathApp(settings: settings));
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Proof Search Limit'));
    await tester.pumpAndSettle();
    expect(find.text('Formulas to try: 5,000'), findsOneWidget);

    // The test font is wide enough to push it down.
    await tester.ensureVisible(find.byType(Slider));
    await tester.drag(find.byType(Slider), const Offset(300, 0));
    await tester.pumpAndSettle();
    expect(settings.searchLimit, 20000);
    expect(find.text('Formulas to try: 20,000'), findsOneWidget);
    expect(find.text('20,000 formulas'), findsOneWidget);
    expect(tester.takeException(), isNull); // fits on a phone

    await tester.tap(find.text('Reset to default'));
    await tester.pumpAndSettle();
    expect(settings.searchLimit, defaultSearchLimit);
    expect(find.text('5,000 formulas (default)'), findsOneWidget);
  });

  testWidgets('only suggests raising the limit when that could help', (
    tester,
  ) async {
    usePhoneScreen(tester);
    final usual = findProofInBackground;
    addTearDown(() => findProofInBackground = usual);
    final highest = AppSettings.searchLimitOptions.last;
    for (final (reason, limit, message) in [
      (NoProofReason.limit, defaultSearchLimit, 'You can raise it in Settings'),
      (NoProofReason.limit, highest, 'even with the highest search limit'),
      (NoProofReason.time, defaultSearchLimit, 'ran out of time'),
      (NoProofReason.exhausted, defaultSearchLimit, 'trying every formula'),
      (NoProofReason.noPremises, defaultSearchLimit, 'at least one premise'),
    ]) {
      findProofInBackground = (_, _, _) async => (proof: null, reason: reason);
      final settings = AppSettings(searchLimit: limit);
      addTearDown(settings.dispose);
      await tester.pumpWidget(
        DiscreteMathApp(key: UniqueKey(), settings: settings),
      );
      await tapAndSettle(tester, find.text('Direct Proof'));
      await tapAndSettle(tester, find.text('Create new'));
      await tester.enterText(propositionFields.last, 'p or ~p');
      await tester.pump();
      await tapAndSettle(tester, find.text('Generate proof'));
      expect(find.textContaining(message), findsOneWidget);
      expect(
        find.textContaining('raise it'),
        message.contains('raise it') ? findsOneWidget : findsNothing,
      );
    }
  });

  testWidgets('the editor uses the limit and drops a stale result', (
    tester,
  ) async {
    usePhoneScreen(tester);
    final result = Completer<SearchResult>();
    int? used;
    final usual = findProofInBackground;
    addTearDown(() => findProofInBackground = usual);
    findProofInBackground = (_, _, limit) {
      used = limit;
      return result.future;
    };
    final settings = AppSettings(searchLimit: 10000);
    final arguments = ArgumentLibrary([
      SavedArgument(
        id: 'a',
        name: 'Mine',
        premises: const ['p & q'],
        conclusion: 'p',
        lastEdited: DateTime.now(),
      ),
    ]);
    addTearDown(settings.dispose);
    addTearDown(arguments.dispose);
    await tester.pumpWidget(
      DiscreteMathApp(settings: settings, arguments: arguments),
    );
    await tester.tap(find.text('Direct Proof'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mine'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Generate proof'));
    await tester.pump();
    expect(find.text('Searching...'), findsOneWidget);
    expect(used, 10000);

    await tester.enterText(propositionFields.last, 'q');
    await tester.pump();
    expect(find.text('Generate proof'), findsOneWidget);
    result.complete((proof: null, reason: NoProofReason.limit));
    await tester.pumpAndSettle();
    expect(find.text('Valid argument'), findsNothing);
  });
}
