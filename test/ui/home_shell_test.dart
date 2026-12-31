import 'package:discrete_math_solver/main.dart';
import 'package:discrete_math_solver/ui/models/app_settings.dart';
import 'package:discrete_math_solver/ui/screens/settings_screen.dart';
import 'package:discrete_math_solver/ui/models/saved_table.dart';
import 'package:discrete_math_solver/ui/models/table_library.dart';
import 'package:discrete_math_solver/ui/screens/saved_list_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

Brightness currentBrightness(WidgetTester tester) =>
    Theme.of(tester.element(find.byType(Scaffold).last)).brightness;

Future<void> openSettings(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.settings_outlined));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('bottom bar opens on the saved tables list', (tester) async {
    await tester.pumpWidget(const DiscreteMathApp());
    expect(find.text('Truth Table Generator'), findsOneWidget); // app bar
    expect(find.text('Truth Table'), findsOneWidget); // nav bar label
    expect(find.text('Settings'), findsOneWidget); // nav bar label
    expect(
      find.byType(SavedListScreen<SavedTable, TableLibrary>),
      findsOneWidget,
    );
    expect(find.text('Create new'), findsOneWidget);
  });

  testWidgets('Settings tab opens the settings screen and back', (
    tester,
  ) async {
    await tester.pumpWidget(const DiscreteMathApp());
    await openSettings(tester);
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(find.text('Theme'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.table_chart_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Create new'), findsOneWidget);
  });

  testWidgets('theme choice: Light, Dark and Default (phone)', (tester) async {
    // Tests start with the platform in light mode.
    await tester.pumpWidget(const DiscreteMathApp());
    await openSettings(tester);
    SegmentedButton<ThemeMode> themeButton() =>
        tester.widget(find.byType(SegmentedButton<ThemeMode>));
    expect(themeButton().selected, {ThemeMode.system});
    expect(currentBrightness(tester), Brightness.light);

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(currentBrightness(tester), Brightness.dark);

    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();
    expect(currentBrightness(tester), Brightness.light);

    // Default goes back to following the phone, which is now dark.
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await tester.tap(find.text('Default'));
    await tester.pumpAndSettle();
    expect(themeButton().selected, {ThemeMode.system});
    expect(currentBrightness(tester), Brightness.dark);
  });

  testWidgets('settings fit on a phone, even with large text', (tester) async {
    usePhoneScreen(tester);
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    // With AI on, the most settings there can be.
    final settings = AppSettings(aiEnabled: true);
    addTearDown(settings.dispose);
    await tester.pumpWidget(DiscreteMathApp(settings: settings));
    await openSettings(tester);
    expect(tester.takeException(), isNull); // no overflow

    // Too tall for the screen now, so it scrolls, with a scrollbar.
    final bar = find.descendant(
      of: find.byType(SettingsScreen),
      matching: find.byType(Scrollbar),
    );
    expect(tester.widget<Scrollbar>(bar).thumbVisibility, isTrue);
    final lastTile = find.text('Delete all arguments');
    expect(lastTile.hitTestable(), findsNothing);
    await tester.ensureVisible(lastTile);
    await tester.pumpAndSettle();
    expect(lastTile.hitTestable(), findsOneWidget);
  });

  testWidgets('starts in dark mode when the phone is in dark mode', (
    tester,
  ) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await tester.pumpWidget(const DiscreteMathApp());
    expect(currentBrightness(tester), Brightness.dark);
  });

  testWidgets('1 / 0 setting changes the table and the symbol buttons', (
    tester,
  ) async {
    await openNewTable(tester);
    // Default: T/F everywhere, including the quick-insert buttons.
    expect(find.byTooltip('True'), findsOneWidget);
    expect(find.text('T'), findsWidgets);
    expect(find.text('1'), findsNothing);

    // Switch to 1/0 in Settings, then open a new table again.
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    await openSettings(tester);
    await tester.tap(find.text('1 / 0'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.table_chart_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create new'));
    await tester.pumpAndSettle();
    await tester.enterText(propositionFields, 'p -> q');
    await tester.pumpAndSettle();

    expect(find.text('T'), findsNothing);
    expect(find.text('F'), findsNothing);
    expect(find.text('1'), findsWidgets);
    // Constants in headers and summary chips follow the setting too.
    await tester.enterText(propositionFields, 'p & T -> false');
    await tester.pumpAndSettle();
    expect(find.text('p ∧ 1 → 0'), findsOneWidget); // result header
    expect(find.text('p ∧ 1 → 0:  Contingency'), findsOneWidget); // chip
    await tester.enterText(propositionFields, 'p -> q');
    await tester.pumpAndSettle();

    // The True/False buttons now insert 1 and 0.
    await tester.tap(find.byTooltip('True'));
    await tester.pump();
    expect(find.text('p -> q1'), findsOneWidget);
  });

  testWidgets('opens with given settings', (tester) async {
    final settings = AppSettings(themeMode: ThemeMode.dark, useBinary: true);
    addTearDown(settings.dispose);
    await openNewTable(tester, app: DiscreteMathApp(settings: settings));
    expect(currentBrightness(tester), Brightness.dark);
    expect(find.text('0'), findsWidgets);
  });
}
