import 'package:discrete_math_solver/main.dart';
import 'package:discrete_math_solver/ui/models/argument_library.dart';
import 'package:discrete_math_solver/ui/models/saved_argument.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

/// The argument-name field in the editor's app bar.
Finder get nameField =>
    find.descendant(of: find.byType(AppBar), matching: find.byType(TextField));

Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  late ArgumentLibrary arguments;

  setUp(() => arguments = ArgumentLibrary());
  tearDown(() => arguments.dispose());

  /// Starts the app on the Valid Argument tab.
  Future<void> openTab(WidgetTester tester) async {
    await tester.pumpWidget(DiscreteMathApp(arguments: arguments));
    await tapAndSettle(tester, find.text('Valid Argument'));
  }

  testWidgets('Create new opens the stub editor; saving lists it', (
    tester,
  ) async {
    usePhoneScreen(tester);
    await openTab(tester);
    expect(find.text('Valid Argument Solver'), findsOneWidget);
    expect(tester.takeException(), isNull); // three tabs fit on a phone

    await tapAndSettle(tester, find.text('Create new'));
    expect(find.text('Stub'), findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget);
    await tester.enterText(nameField, 'Modus ponens');
    await tapAndSettle(tester, find.text('Save'));
    expect(arguments.items.single.name, 'Modus ponens');

    // Saved, so back needs no confirmation; the list shows it.
    await tapAndSettle(tester, find.byType(BackButton));
    expect(find.text('Modus ponens'), findsOneWidget);
    expect(find.text('Last edited Just now'), findsOneWidget);
  });

  testWidgets('a renamed argument asks before leaving unsaved', (tester) async {
    arguments.save(
      SavedArgument(id: 'a', name: 'Old', lastEdited: DateTime.now()),
    );
    await openTab(tester);
    await tapAndSettle(tester, find.text('Old'));
    await tester.enterText(nameField, 'New');
    await tapAndSettle(tester, find.byType(BackButton));
    expect(find.text('Unsaved changes'), findsOneWidget);
    await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Save'));
    expect(arguments.items.single.name, 'New');
    expect(arguments.items.single.id, 'a');
  });

  testWidgets('swipe deletes an argument, Undo brings it back', (tester) async {
    arguments.save(
      SavedArgument(id: 'a', name: 'Gone', lastEdited: DateTime.now()),
    );
    await openTab(tester);
    await tester.drag(find.text('Gone'), const Offset(-500, 0));
    await tester.pumpAndSettle();
    expect(arguments.items, isEmpty);
    await tapAndSettle(tester, find.text('Undo'));
    expect(arguments.items.single.name, 'Gone');
  });

  testWidgets('Settings can delete all arguments', (tester) async {
    for (final id in ['a', 'b']) {
      arguments.save(
        SavedArgument(id: id, name: id, lastEdited: DateTime.now()),
      );
    }
    await tester.pumpWidget(DiscreteMathApp(arguments: arguments));
    await tapAndSettle(tester, find.byIcon(Icons.settings_outlined));
    expect(find.text('2 saved arguments'), findsOneWidget);
    await tapAndSettle(tester, find.text('Delete all arguments'));
    await tapAndSettle(tester, find.text('Delete all'));
    expect(arguments.items, isEmpty);
    expect(find.text('No saved arguments'), findsOneWidget);
  });

  test('saved arguments come back on the next load', () async {
    SharedPreferences.setMockInitialValues({});
    (await ArgumentLibrary.load()).save(
      SavedArgument(id: 'a', name: 'Kept', lastEdited: DateTime(2026, 12)),
    );
    final reloaded = (await ArgumentLibrary.load()).items.single;
    expect(reloaded.name, 'Kept');
    expect(reloaded.lastEdited, DateTime(2026, 12));
  });
}
