import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  testWidgets('help dialog shows a ruled notation table', (tester) async {
    usePhoneScreen(tester);

    await openNewTable(tester);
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
    // The text above the table is about truth tables.
    expect(find.textContaining('compare several'), findsOneWidget);
    // Nothing overflowed at phone width.
    expect(tester.takeException(), isNull);
  });
}
