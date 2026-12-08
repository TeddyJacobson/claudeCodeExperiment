import 'package:discrete_math_solver/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('typing a proposition updates the table', (tester) async {
    await tester.pumpWidget(const DiscreteMathApp());

    // Default example.
    expect(find.text('p → q'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'p | ~p');
    await tester.pump();
    expect(find.text('p ∨ ¬p:  Tautology'), findsOneWidget);
  });

  testWidgets('symbol buttons insert at the cursor', (tester) async {
    await tester.pumpWidget(const DiscreteMathApp());
    await tester.enterText(find.byType(TextField), 'p');
    await tester.tap(find.widgetWithText(OutlinedButton, '∧'));
    await tester.pump();
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller!.text, 'p∧');
  });

  testWidgets('parse errors are shown', (tester) async {
    await tester.pumpWidget(const DiscreteMathApp());
    await tester.enterText(find.byType(TextField), 'p &');
    await tester.pump();
    expect(find.textContaining('Line 1, column 4'), findsOneWidget);
  });
}
