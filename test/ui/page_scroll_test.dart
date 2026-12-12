import 'package:discrete_math_solver/main.dart';
import 'package:discrete_math_solver/ui/widgets/truth_table_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Regression: with several propositions the page overflowed on phones
  // because only the table could scroll.
  testWidgets('many propositions on a phone: whole page scrolls, no overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(384, 853); // the user's phone
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const DiscreteMathApp());
    for (var i = 0; i < 7; i++) {
      await tester.ensureVisible(find.text('Add proposition'));
      await tester.tap(find.text('Add proposition'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextField).last,
        'p & q || ${i.isEven ? 'T' : 'F'}',
      );
      await tester.pumpAndSettle();
    }
    expect(find.byType(TextField), findsNWidgets(8));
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
    // on screen (above the bottom navigation bar).
    page.position.jumpTo(page.position.maxScrollExtent);
    await tester.pumpAndSettle();
    final tableBottom = tester.getBottomLeft(find.byType(TruthTableView)).dy;
    final barTop = tester.getTopLeft(find.byType(NavigationBar)).dy;
    expect(tableBottom, lessThanOrEqualTo(barTop));
  });

  testWidgets('wide table scrolls sideways with a visible scrollbar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(384, 853);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const DiscreteMathApp());
    await tester.enterText(
      find.byType(TextField),
      '(a & b) || (c & d) -> (e <-> f) xor (g || h)',
    );
    await tester.pumpAndSettle();

    final tableScroll = find.ancestor(
      of: find.byType(TruthTableView),
      matching: find.byType(Scrollable),
    );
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
    expect(tableScroll, findsOneWidget); // only the page scrolls vertically
    final tableScrollbar = tester.widget<Scrollbar>(
      find.descendant(
        of: find.byType(TruthTableView),
        matching: find.byType(Scrollbar),
      ),
    );
    expect(tableScrollbar.thumbVisibility, isTrue);
  });
}
