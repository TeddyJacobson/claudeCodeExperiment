import 'package:discrete_math_solver/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'phone_screen.dart';

void main() {
  testWidgets('help dialog shows a ruled notation table', (tester) async {
    usePhoneScreen(tester);

    await tester.pumpWidget(const DiscreteMathApp());
    await tester.tap(find.byTooltip('Syntax help'));
    await tester.pumpAndSettle();

    final table = tester.widget<Table>(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(Table),
      ),
    );
    expect(table.border, isNotNull);
    for (final header in ['Name', 'Symbol', 'Type', 'NAND', 'XOR']) {
      expect(find.text(header), findsOneWidget, reason: header);
    }
    // Nothing overflowed at phone width.
    expect(tester.takeException(), isNull);
  });
}
