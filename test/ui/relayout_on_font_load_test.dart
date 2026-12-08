import 'package:discrete_math_solver/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Regression: on web, the table measured column widths before the
  // fallback font for → loaded, leaving "p → q" clipped until the next edit.
  testWidgets('truth table is laid out afresh when fonts load',
      (tester) async {
    await tester.pumpWidget(const DiscreteMathApp());
    final before = tester.renderObject<RenderTable>(find.byType(Table));

    // What the engine sends once a downloaded font is ready.
    // ignore: invalid_use_of_protected_member
    await tester.binding.handleSystemMessage({'type': 'fontsChange'});
    await tester.pump();

    final after = tester.renderObject<RenderTable>(find.byType(Table));
    expect(identical(before, after), isFalse);
  });
}
