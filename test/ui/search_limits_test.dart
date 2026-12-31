import 'dart:async';

import 'package:discrete_math_solver/logic/parser.dart';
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
    final proof = await searchInBackground(
      premises,
      conclusion,
      const SearchLimits(),
    );
    expect(checkProof(proof!, premises, conclusion), isTrue);
  });

  test('limits are saved; unknown stored values fall back', () async {
    SharedPreferences.setMockInitialValues({});
    const higher = SearchLimits(formulas: 20000, sizeFactor: 1.5);
    (await AppSettings.load()).searchLimits = higher;
    expect((await AppSettings.load()).searchLimits, higher);

    SharedPreferences.setMockInitialValues({'search_formulas': -3});
    expect((await AppSettings.load()).searchLimits, const SearchLimits());
  });

  test('the default limits are among the choices', () {
    const usual = SearchLimits();
    expect(AppSettings.formulaOptions, contains(usual.formulas));
    expect(AppSettings.sizeFactorOptions, contains(usual.sizeFactor));
  });

  testWidgets('Settings: change the limits, then reset them', (tester) async {
    usePhoneScreen(tester);
    final settings = AppSettings();
    addTearDown(settings.dispose);
    await tester.pumpWidget(DiscreteMathApp(settings: settings));
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('hMax search limits'));
    await tester.pumpAndSettle();
    expect(find.text('Formulas to try: 5,000'), findsOneWidget);

    await tester.drag(find.byType(Slider).first, const Offset(300, 0));
    await tester.pumpAndSettle();
    expect(settings.searchLimits, const SearchLimits(formulas: 20000));
    expect(find.text('Formulas to try: 20,000'), findsOneWidget);
    expect(find.text('20,000 formulas, size normal'), findsOneWidget);
    expect(tester.takeException(), isNull); // fits on a phone

    await tester.tap(find.text('Reset to default'));
    await tester.pumpAndSettle();
    expect(settings.searchLimits, const SearchLimits());
  });

  testWidgets('the editor uses the limits and drops a stale result', (
    tester,
  ) async {
    usePhoneScreen(tester);
    final result = Completer<Proof?>();
    SearchLimits? used;
    final usual = findProofInBackground;
    addTearDown(() => findProofInBackground = usual);
    findProofInBackground = (_, _, limits) {
      used = limits;
      return result.future;
    };
    const higher = SearchLimits(formulas: 10000);
    final settings = AppSettings(searchLimits: higher);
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
    expect(used, higher);

    await tester.enterText(propositionFields.last, 'q');
    await tester.pump();
    expect(find.text('Generate proof'), findsOneWidget);
    result.complete(null);
    await tester.pumpAndSettle();
    expect(find.text('Valid argument'), findsNothing);
  });
}
