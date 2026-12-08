import 'package:discrete_math_solver/main.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('typing a proposition updates the table', (tester) async {
    await tester.pumpWidget(const DiscreteMathApp());

    // Default example.
    expect(find.text('p → q'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'p || ~p');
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

  testWidgets('symbol bar offers ↑ but not easy-to-type parentheses',
      (tester) async {
    await tester.pumpWidget(const DiscreteMathApp());
    expect(find.widgetWithText(OutlinedButton, '↑'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, '('), findsNothing);
    expect(find.widgetWithText(OutlinedButton, ')'), findsNothing);
  });

  // Regression: on desktop/web the Scrollbar had no controller and threw
  // "ScrollController has no ScrollPosition attached" when scrolled.
  testWidgets(
    'large tables scroll both ways without scrollbar errors',
    (tester) async {
      await tester.pumpWidget(const DiscreteMathApp());
      await tester.enterText(
        find.byType(TextField),
        '(a & b) || (c & d) -> (e <-> f) xor (g || h)',
      );
      await tester.pump();

      // Mouse-wheel scrolling is what triggered the bug in Chrome.
      final mouse = TestPointer(1, PointerDeviceKind.mouse)
        // Near the top-left: the table's centre is far off-screen.
        ..hover(tester.getTopLeft(find.byType(Table)) + const Offset(20, 20));
      await tester.sendEventToBinding(mouse.scroll(const Offset(0, 300)));
      await tester.sendEventToBinding(mouse.scroll(const Offset(300, 0)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.windows),
  );

  testWidgets('parse errors are shown', (tester) async {
    await tester.pumpWidget(const DiscreteMathApp());
    await tester.enterText(find.byType(TextField), 'p &');
    await tester.pump();
    expect(find.textContaining('Column 4'), findsOneWidget);
  });

  testWidgets('each proposition gets its own field', (tester) async {
    await tester.pumpWidget(const DiscreteMathApp());

    // Add a second proposition; it becomes a second result column.
    await tester.tap(find.text('Add proposition'));
    await tester.pump();
    expect(find.byType(TextField), findsNWidgets(2));
    await tester.enterText(find.byType(TextField).last, 'p & ~p');
    await tester.pump();
    expect(find.text('p → q:  Contingency'), findsOneWidget);
    expect(find.text('p ∧ ¬p:  Contradiction'), findsOneWidget);

    // An error in one field leaves the other proposition's table intact.
    await tester.enterText(find.byType(TextField).first, 'p &');
    await tester.pump();
    expect(find.textContaining('Column 4'), findsOneWidget);
    expect(find.text('p ∧ ¬p:  Contradiction'), findsOneWidget);

    // Removing the broken field clears its error.
    await tester.tap(find.byTooltip('Remove proposition 1'));
    await tester.pump();
    expect(find.byType(TextField), findsOneWidget);
    expect(find.textContaining('Column 4'), findsNothing);
  });

  testWidgets('symbol buttons target the focused field', (tester) async {
    await tester.pumpWidget(const DiscreteMathApp());
    await tester.tap(find.text('Add proposition'));
    await tester.pump();
    await tester.enterText(find.byType(TextField).first, 'q');
    await tester.tap(find.widgetWithText(OutlinedButton, '∨'));
    await tester.pump();
    final fields = tester.widgetList<TextField>(find.byType(TextField));
    expect(fields.map((f) => f.controller!.text), ['q∨', '']);
  });
}
