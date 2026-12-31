/// Shared helpers for widget tests.
library;

import 'package:discrete_math_solver/main.dart';
import 'package:discrete_math_solver/ui/widgets/proposition_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The proposition text fields (not [nameField]).
Finder get propositionFields => find.descendant(
  of: find.byType(PropositionField),
  matching: find.byType(TextField),
);

/// The item's name field in an editor's app bar.
Finder get nameField =>
    find.descendant(of: find.byType(AppBar), matching: find.byType(TextField));

Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Starts [app], taps "Create new" and types [text] into the editor's
/// first proposition (skipped when empty).
Future<void> openNewTable(
  WidgetTester tester, {
  String text = 'p -> q',
  Widget app = const DiscreteMathApp(),
}) async {
  await tester.pumpWidget(app);
  await tester.tap(find.text('Create new'));
  await tester.pumpAndSettle();
  if (text.isNotEmpty) {
    await tester.enterText(propositionFields, text);
    await tester.pumpAndSettle();
  }
}

/// Logical size of the user's phone (Samsung S21 Ultra, SM G998U).
const phoneSize = Size(384, 853);

/// Makes [tester] render at [phoneSize] for the rest of the test.
void usePhoneScreen(WidgetTester tester) {
  tester.view.physicalSize = phoneSize;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}
