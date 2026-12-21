import 'package:discrete_math_solver/ui/widgets/truth_table_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'editor_helpers.dart';

import 'phone_screen.dart';

void main() {
  // Regression: with several propositions the page overflowed on phones
  // because only the table could scroll.
  testWidgets('many propositions on a phone: whole page scrolls, no overflow', (
    tester,
  ) async {
    usePhoneScreen(tester);

    await openNewTable(tester);
    for (var i = 0; i < 7; i++) {
      await tester.ensureVisible(find.text('Add proposition'));
      await tester.tap(find.text('Add proposition'));
      await tester.pumpAndSettle();
      await tester.enterText(
        propositionFields.last,
        'p & q || ${i.isEven ? 'T' : 'F'}',
      );
      await tester.pumpAndSettle();
    }
    expect(propositionFields, findsNWidgets(8));
    expect(tester.takeException(), isNull); // no RenderFlex overflow

    // The page (not just the table) is scrollable, and its scrollbar is
    // kept visible.
    final pageScrollbar = tester.widget<Scrollbar>(
      find.byType(Scrollbar).first,
    );
    expect(pageScrollbar.thumbVisibility, isTrue);
    final page = tester.state<ScrollableState>(find.byType(Scrollable).first);
    expect(page.position.maxScrollExtent, greaterThan(0));

    // Scrolling the page all the way down brings the table's last row
    // on screen (the editor is full screen, with no bottom bar).
    page.position.jumpTo(page.position.maxScrollExtent);
    await tester.pumpAndSettle();
    final tableBottom = tester.getBottomLeft(find.byType(TruthTableView)).dy;
    expect(tableBottom, lessThanOrEqualTo(phoneSize.height));
  });

  testWidgets('wide table scrolls sideways with a visible scrollbar', (
    tester,
  ) async {
    usePhoneScreen(tester);

    await openNewTable(tester);
    await tester.enterText(
      propositionFields,
      '(a & b) || (c & d) -> (e <-> f) xor (g || h)',
    );
    await tester.pumpAndSettle();

    // Only the page scrolls vertically: one scrollable above the table...
    final verticalScrolls = find.ancestor(
      of: find.byType(TruthTableView),
      matching: find.byType(Scrollable),
    );
    expect(verticalScrolls, findsOneWidget);
    // ...and the table's own scrollable is horizontal.
    final horizontal = tester
        .stateList<ScrollableState>(
          find.descendant(
            of: find.byType(TruthTableView),
            matching: find.byType(Scrollable),
          ),
        )
        .single;
    expect(horizontal.position.axis, Axis.horizontal);
    expect(horizontal.position.maxScrollExtent, greaterThan(0));
    final tableScrollbar = tester.widget<Scrollbar>(
      find.descendant(
        of: find.byType(TruthTableView),
        matching: find.byType(Scrollbar),
      ),
    );
    expect(tableScrollbar.thumbVisibility, isTrue);
  });
}
