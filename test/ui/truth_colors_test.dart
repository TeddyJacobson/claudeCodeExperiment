import 'package:discrete_math_solver/ui/theme/truth_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'editor_helpers.dart';

/// Colour of the span covering [text] inside [span], or null if none.
Color? colorOf(InlineSpan span, String text) {
  Color? found;
  span.visitChildren((child) {
    if (child is TextSpan && child.text == text) {
      found = child.style?.color;
      return false;
    }
    return true;
  });
  return found;
}

void main() {
  late TruthColors colors;

  Future<void> pumpApp(WidgetTester tester) async {
    await openNewTable(tester);
    colors = TruthColors.of(tester.element(find.byType(Scaffold).last));
  }

  testWidgets('proposition fields colour T green and F red', (tester) async {
    await pumpApp(tester);
    await tester.enterText(propositionFields, 'T & p | F');
    await tester.pump();

    final field = tester.widget<EditableText>(
      find.descendant(
        of: propositionFields,
        matching: find.byType(EditableText),
      ),
    );
    final span = field.controller.buildTextSpan(
      context: tester.element(propositionFields),
      withComposing: false,
    );
    expect(colorOf(span, 'T'), colors.trueColor);
    expect(colorOf(span, 'F'), colors.falseColor);
    expect(colorOf(span, ' & p | '), isNull);
  });

  testWidgets('binary display shows any constant spelling as 1/0', (
    tester,
  ) async {
    await pumpApp(tester);
    final span = colors.highlightConstants('T & false', binary: true);
    expect(span.toPlainText(), '1 & 0');
    expect(colorOf(span, '1'), colors.trueColor);
    expect(colorOf(span, '0'), colors.falseColor);
    // Without it the text is left exactly as written.
    expect(colors.highlightConstants('T & false').toPlainText(), 'T & false');
  });

  testWidgets('T and F symbol buttons are coloured', (tester) async {
    await pumpApp(tester);
    Text button(String symbol) => tester.widget<Text>(
      find.descendant(
        of: find.widgetWithText(OutlinedButton, symbol),
        matching: find.byType(Text),
      ),
    );
    expect(colorOf(button('T').textSpan!, 'T'), colors.trueColor);
    expect(colorOf(button('F').textSpan!, 'F'), colors.falseColor);
    expect(colorOf(button('∧').textSpan!, '∧'), isNull);
  });

  testWidgets('table shows true values green and false values red', (
    tester,
  ) async {
    await pumpApp(tester);
    final cells = tester
        .widgetList<Text>(
          find.descendant(of: find.byType(Table), matching: find.byType(Text)),
        )
        .map((t) => t.textSpan!)
        .toList();
    final trueCells = cells.where((s) => s.toPlainText() == 'T');
    final falseCells = cells.where((s) => s.toPlainText() == 'F');
    expect(trueCells, isNotEmpty);
    expect(falseCells, isNotEmpty);
    expect(trueCells.map((s) => s.style?.color).toSet(), {colors.trueColor});
    expect(falseCells.map((s) => s.style?.color).toSet(), {colors.falseColor});
  });
}
