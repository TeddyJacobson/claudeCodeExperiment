import 'dart:convert';

import 'package:discrete_math_solver/logic/parser.dart';
import 'package:discrete_math_solver/logic/proof_search.dart';
import 'package:discrete_math_solver/main.dart';
import 'package:discrete_math_solver/ui/models/api_key_store.dart';
import 'package:discrete_math_solver/ui/models/app_settings.dart';
import 'package:discrete_math_solver/ui/models/argument_library.dart';
import 'package:discrete_math_solver/ui/models/saved_argument.dart';
import 'package:discrete_math_solver/ui/models/saved_table.dart';
import 'package:discrete_math_solver/ui/models/table_library.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../ai/helpers.dart';
import 'helpers.dart';

/// Common Android screens, in logical pixels.
const _screens = {
  'small phone, or a large display size setting': Size(320, 568),
  'Galaxy Z Fold, closed': Size(344, 882),
  'older 16:9 phone': Size(360, 640),
  'Galaxy S and A': Size(360, 800),
  'Galaxy Ultra': phoneSize,
  'Pixel': Size(412, 915),
  'Galaxy Z Fold, open': Size(674, 841),
};

/// Android's font size setting goes from 0.85 to 2.
const _fontSizes = [1.0, 1.3, 2.0];

const _longName = 'A saved name that is long enough to need several lines';

final _edited = DateTime(2026, 12, 30);

TableLibrary _savedTables() => TableLibrary([
  SavedTable(
    id: 't',
    name: _longName,
    propositions: const ['(p & q) -> (r || s)', 'p xor q'],
    lastEdited: _edited,
  ),
]);

void main() {
  // Tests normally draw every letter as a wide square; the app's own fonts
  // show what really fits.
  setUpAll(() async {
    final fonts = jsonDecode(await rootBundle.loadString('FontManifest.json'));
    for (final font in fonts as List) {
      final loader = FontLoader(font['family'] as String);
      for (final file in font['fonts'] as List) {
        loader.addFont(rootBundle.load(file['asset'] as String));
      }
      await loader.load();
    }
  });

  testWidgets('a large font size moves the date under a saved name', (
    tester,
  ) async {
    usePhoneScreen(tester);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final tables = _savedTables();
    addTearDown(tables.dispose);
    await tester.pumpWidget(DiscreteMathApp(library: tables));
    Rect name() => tester.getRect(find.text(_longName));
    Rect date() => tester.getRect(find.textContaining('Last edited'));
    expect(date().left, greaterThan(name().right));

    tester.platformDispatcher.textScaleFactorTestValue = 2;
    await tester.pumpAndSettle();
    expect(date().top, greaterThanOrEqualTo(name().bottom));
  });

  testWidgets('"Untitled" fits in the app bar', (tester) async {
    usePhoneScreen(tester);
    await tester.pumpWidget(const DiscreteMathApp());
    // This editor has the most buttons beside the name.
    await tapAndSettle(tester, find.byIcon(Icons.fact_check_outlined));
    await tapAndSettle(tester, find.text('Create new'));
    for (final size in _screens.values) {
      tester.view.physicalSize = size;
      await tester.pumpAndSettle();
      final hint = tester.renderObject<RenderParagraph>(
        find.descendant(
          of: find.text('Untitled'),
          matching: find.byType(RichText),
        ),
      );
      expect(
        hint.size.width,
        greaterThanOrEqualTo(hint.getMaxIntrinsicWidth(double.infinity)),
        reason: '$size',
      );
    }
  });

  testWidgets('a long result is wrapped, not cut off', (tester) async {
    usePhoneScreen(tester);
    await openNewTable(tester, text: List.filled(20, 'p').join(' & '));
    final result = find.textContaining('Contingency');
    final text = tester.renderObject<RenderParagraph>(
      find.descendant(of: result, matching: find.byType(RichText)),
    );
    expect(text.size.height, greaterThan(30)); // more than one line
    expect(text.didExceedMaxLines, isFalse);
    expect(tester.getRect(result).right, lessThan(phoneSize.width));
  });

  for (final MapEntry(key: name, value: size) in _screens.entries) {
    for (final fontSize in _fontSizes) {
      testWidgets('every page fits: $name, font size $fontSize', (
        tester,
      ) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = fontSize;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await _visitEveryPage(tester);
      });
    }
  }
}

/// Opens each page and dialog, failing if anything on one overflows.
Future<void> _visitEveryPage(WidgetTester tester) async {
  void check(String page) =>
      expect(tester.takeException(), isNull, reason: page);

  Future<void> tap(Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tapAndSettle(tester, finder);
  }

  SharedPreferences.setMockInitialValues({});
  final settings = await AppSettings.load();
  settings.aiEnabled = true;
  final apiKey = ApiKeyStore(key: 'sk-ant-test');
  final premises = ['(p & q) -> (r || s)', 'p & q', '~r'];
  final tables = _savedTables();
  final arguments = ArgumentLibrary([
    SavedArgument(
      id: 'a',
      name: _longName,
      premises: premises,
      conclusion: 's',
      proof: findProof([
        for (final premise in premises) parseProposition(premise),
      ], parseProposition('s')),
      explanation: 'The premises lead to the conclusion in a few steps.',
      lastEdited: _edited,
    ),
  ]);
  addTearDown(settings.dispose);
  addTearDown(apiKey.dispose);
  addTearDown(tables.dispose);
  addTearDown(arguments.dispose);
  await tester.pumpWidget(
    DiscreteMathApp(
      settings: settings,
      apiKey: apiKey,
      library: tables,
      arguments: arguments,
    ),
  );
  await tester.pumpAndSettle();

  for (var step = 1; step <= 4; step++) {
    check('tutorial$step');
    await tapAndSettle(tester, find.text(step == 4 ? 'Done' : 'Next'));
  }
  final savedItem = find.textContaining('A saved name');

  check('tables');
  await tapAndSettle(tester, savedItem.first);
  check('table editor');
  await tapAndSettle(tester, find.byIcon(Icons.help_outline));
  check('syntax help');
  await tapAndSettle(tester, find.text('Close'));
  await tester.enterText(nameField, '');
  await tapAndSettle(tester, find.byType(BackButton));
  check('unsaved changes');
  await tapAndSettle(tester, find.text('Discard'));

  await tapAndSettle(tester, find.byIcon(Icons.fact_check_outlined));
  await tapAndSettle(tester, savedItem);
  check('argument editor');
  await tester.ensureVisible(find.text('Justification'));
  await tester.pumpAndSettle();
  check('proof');
  await tapAndSettle(tester, find.byIcon(Icons.menu_book_outlined));
  check('rules');
  await tapAndSettle(tester, find.text('Close'));
  await tapAndSettle(tester, find.byType(BackButton));

  await tapAndSettle(tester, find.byIcon(Icons.settings_outlined));
  check('settings');
  await tap(find.text('Proof Search Limit'));
  check('search limit');
  await tapAndSettle(tester, find.text('Done'));
  await tap(find.text('Compare the solver and Claude'));
  // Claude never answers properly here, so this shows the solver's results and
  // an error message.
  fakeClaude((_) async => json({'error': <String, String>{}}, 529));
  await tap(find.text('Start comparison'));
  expect(find.textContaining('Stopped early'), findsOneWidget);
  check('comparison');
  await tapAndSettle(tester, find.byType(BackButton));
  await tap(find.text('Delete all truth tables'));
  check('delete all');
  await tapAndSettle(tester, find.text('Cancel'));
  await tester.ensureVisible(find.text('Delete all arguments'));
  await tester.pumpAndSettle();
  check('settings end');
}
