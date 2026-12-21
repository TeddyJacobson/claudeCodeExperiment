import 'package:discrete_math_solver/main.dart';
import 'package:discrete_math_solver/ui/models/saved_table.dart';
import 'package:discrete_math_solver/ui/models/table_library.dart';
import 'package:discrete_math_solver/ui/screens/table_list_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'editor_helpers.dart';
import 'phone_screen.dart';

/// The table-name field in the editor's app bar.
Finder get nameField =>
    find.descendant(of: find.byType(AppBar), matching: find.byType(TextField));

Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  late TableLibrary library;

  setUp(() => library = TableLibrary());
  tearDown(() => library.dispose());

  testWidgets('create, name and save a table; it appears in the list', (
    tester,
  ) async {
    await openNewTable(
      tester,
      text: 'p & q',
      app: DiscreteMathApp(library: library),
    );
    // The editor: back arrow, name in the middle, Save on the right.
    expect(find.byType(BackButton), findsOneWidget);
    expect(find.text('Truth Table Generator'), findsNothing);
    // The bar is shaded apart from the page, before any scrolling.
    final bar = tester.widget<AppBar>(find.byType(AppBar).last);
    final colors = Theme.of(tester.element(find.byType(AppBar).last))
        .colorScheme;
    expect(bar.backgroundColor, colors.surfaceContainer);
    expect(bar.backgroundColor, isNot(colors.surface));
    // Save is bold; the "Untitled" placeholder is faded.
    final save = tester.widget<Text>(find.text('Save'));
    expect(save.style?.fontWeight, FontWeight.bold);
    final hint = tester.widget<TextField>(nameField).decoration!.hintStyle!;
    expect(hint.color!.a, lessThan(0.5));
    await tester.enterText(nameField, 'Conjunction');
    await tapAndSettle(tester, find.text('Save'));
    expect(find.text('Saved "Conjunction"'), findsOneWidget);
    expect(library.tables.single.propositions, ['p & q']);

    // Saved, so going back needs no confirmation.
    await tapAndSettle(tester, find.byType(BackButton));
    expect(find.text('Truth Table Generator'), findsOneWidget);
    expect(find.text('Conjunction'), findsOneWidget);
    expect(find.text('Last edited Just now'), findsOneWidget);
  });

  testWidgets('tapping a saved table reopens it in the editor', (tester) async {
    library.save(
      SavedTable(
        id: 'x',
        name: 'XYZ',
        propositions: const ['p -> q', 'q -> r'],
        showSteps: false,
        lastEdited: DateTime(2026, 12, 1),
      ),
    );
    await tester.pumpWidget(DiscreteMathApp(library: library));
    expect(find.text('Last edited Dec 1, 2026'), findsOneWidget);

    await tapAndSettle(tester, find.text('XYZ'));
    expect(propositionFields, findsNWidgets(2));
    expect(find.text('q -> r'), findsOneWidget);
    expect(find.text('XYZ'), findsOneWidget); // in the name field
    final steps = tester.widget<FilterChip>(find.byType(FilterChip));
    expect(steps.selected, isFalse);

    // Editing and saving updates the same entry rather than adding one.
    await tester.enterText(propositionFields.first, 'p');
    await tapAndSettle(tester, find.text('Save'));
    expect(library.tables.single.propositions, ['p', 'q -> r']);
  });

  testWidgets('a blank name is saved as "Untitled"', (tester) async {
    await openNewTable(tester, app: DiscreteMathApp(library: library));
    await tapAndSettle(tester, find.text('Save'));
    expect(library.tables.single.name, 'Untitled');
  });

  testWidgets('leaving with unsaved changes asks first', (tester) async {
    await openNewTable(tester, app: DiscreteMathApp(library: library));

    // Cancel stays in the editor.
    await tapAndSettle(tester, find.byType(BackButton));
    expect(find.text('Unsaved changes'), findsOneWidget);
    await tapAndSettle(tester, find.text('Cancel'));
    expect(propositionFields, findsOneWidget);

    // Discard leaves without saving (Android back gesture too).
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tapAndSettle(tester, find.text('Discard'));
    expect(find.text('Create new'), findsOneWidget);
    expect(library.tables, isEmpty);

    // Save from the dialog saves, then leaves.
    await tapAndSettle(tester, find.text('Create new'));
    await tester.enterText(propositionFields, 'q');
    await tapAndSettle(tester, find.byType(BackButton));
    await tapAndSettle(
      tester,
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Save'),
      ),
    );
    expect(find.text('Create new'), findsOneWidget);
    expect(library.tables.single.propositions, ['q']);
  });

  testWidgets('an untouched new table leaves without asking', (tester) async {
    await openNewTable(
      tester,
      text: '',
      app: DiscreteMathApp(library: library),
    );
    await tapAndSettle(tester, find.byType(BackButton));
    expect(find.text('Unsaved changes'), findsNothing);
    expect(find.text('Create new'), findsOneWidget);
  });

  testWidgets('swipe deletes a table, Undo brings it back', (tester) async {
    library.save(
      SavedTable(
        id: 'a',
        name: 'abc',
        propositions: const ['p'],
        lastEdited: DateTime.now(),
      ),
    );
    await tester.pumpWidget(DiscreteMathApp(library: library));
    await tester.drag(find.text('abc'), const Offset(-500, 0));
    await tester.pumpAndSettle();
    expect(library.tables, isEmpty);
    expect(find.text('Deleted "abc"'), findsOneWidget);

    await tapAndSettle(tester, find.text('Undo'));
    expect(library.tables.single.name, 'abc');
    expect(find.text('abc'), findsOneWidget);
  });

  testWidgets('long names wrap in the list, capped at 100 characters', (
    tester,
  ) async {
    usePhoneScreen(tester);
    final long = 'Very long name ' * 10; // 150 characters
    library
      ..save(
        SavedTable(
          id: 'short',
          name: 'Short',
          propositions: const ['p'],
          lastEdited: DateTime.now(),
        ),
      )
      ..save(
        SavedTable(
          id: 'long',
          name: long,
          propositions: const ['p'],
          lastEdited: DateTime.now(),
        ),
      );
    await tester.pumpWidget(DiscreteMathApp(library: library));
    expect(tester.takeException(), isNull);

    final shown = find.textContaining('Very long name');
    expect(
      tester.widget<Text>(shown).data,
      '${long.substring(0, 100).trimRight()}...',
    );
    // The row grew to fit the wrapped name.
    expect(
      tester
          .getSize(find.ancestor(of: shown, matching: find.byType(ListTile)))
          .height,
      greaterThan(
        tester
            .getSize(
              find.ancestor(
                of: find.text('Short'),
                matching: find.byType(ListTile),
              ),
            )
            .height,
      ),
    );
  });

  testWidgets('a long list shows a scrollbar', (tester) async {
    usePhoneScreen(tester);
    for (var i = 0; i < 30; i++) {
      library.save(
        SavedTable(
          id: '$i',
          name: 'Table $i',
          propositions: const ['p'],
          lastEdited: DateTime(2026, 12, 1, 0, i),
        ),
      );
    }
    await tester.pumpWidget(DiscreteMathApp(library: library));
    final listBar = find.descendant(
      of: find.byType(TableListScreen),
      matching: find.byType(Scrollbar),
    );
    expect(tester.widget<Scrollbar>(listBar).thumbVisibility, isTrue);
    final list = tester.state<ScrollableState>(
      find.descendant(of: listBar, matching: find.byType(Scrollable)),
    );
    expect(list.position.maxScrollExtent, greaterThan(0));
    // Scrolling reaches the oldest table.
    await tester.scrollUntilVisible(find.text('Table 0'), 300);
    expect(find.text('Table 0'), findsOneWidget);
  });

  testWidgets('Settings can delete all tables after a warning', (tester) async {
    for (final id in ['a', 'b', 'c']) {
      library.save(
        SavedTable(
          id: id,
          name: 'Table $id',
          propositions: const ['p'],
          lastEdited: DateTime.now(),
        ),
      );
    }
    await tester.pumpWidget(DiscreteMathApp(library: library));
    await tapAndSettle(tester, find.byIcon(Icons.settings_outlined));
    expect(find.text('3 saved tables'), findsOneWidget);

    // Cancel keeps everything.
    await tapAndSettle(tester, find.text('Delete all truth tables'));
    expect(find.text('Delete all truth tables?'), findsOneWidget);
    expect(find.textContaining('lose all of this data'), findsOneWidget);
    await tapAndSettle(tester, find.text('Cancel'));
    expect(library.tables, hasLength(3));

    // Confirming deletes them all.
    await tapAndSettle(tester, find.text('Delete all truth tables'));
    await tapAndSettle(tester, find.text('Delete all'));
    expect(library.tables, isEmpty);
    expect(find.text('Deleted all truth tables'), findsOneWidget);

    // Nothing left: the option is disabled.
    expect(find.text('No saved truth tables'), findsOneWidget);
    final tile = tester.widget<ListTile>(
      find.ancestor(
        of: find.text('Delete all truth tables'),
        matching: find.byType(ListTile),
      ),
    );
    expect(tile.enabled, isFalse);

    // And the list page is empty.
    await tapAndSettle(tester, find.byIcon(Icons.table_chart_outlined));
    expect(find.text('Table a'), findsNothing);
  });

  testWidgets('list and editor fit on a phone with a long name', (
    tester,
  ) async {
    usePhoneScreen(tester);
    library.save(
      SavedTable(
        id: 'a',
        name: 'A very long truth table name that will not fit on one line',
        propositions: const ['p'],
        lastEdited: DateTime.now(),
      ),
    );
    await tester.pumpWidget(DiscreteMathApp(library: library));
    expect(tester.takeException(), isNull);
    await tapAndSettle(tester, find.textContaining('A very long'));
    expect(tester.takeException(), isNull);
  });
}
