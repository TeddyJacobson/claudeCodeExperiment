import 'package:discrete_math_solver/main.dart';
import 'package:discrete_math_solver/ui/models/app_settings.dart';
import 'package:discrete_math_solver/ui/screens/settings_screen.dart';
import 'package:discrete_math_solver/ui/screens/truth_table_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'phone_screen.dart';

Brightness currentBrightness(WidgetTester tester) =>
    Theme.of(tester.element(find.byType(NavigationBar))).brightness;

Future<void> openSettings(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.settings_outlined));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('bottom bar opens on the truth table', (tester) async {
    await tester.pumpWidget(const DiscreteMathApp());
    expect(find.text('Truth Table Generator'), findsOneWidget); // app bar
    expect(find.text('Truth Table'), findsOneWidget); // nav bar label
    expect(find.text('Settings'), findsOneWidget); // nav bar label
    expect(find.byType(TruthTableScreen), findsOneWidget);
    // The old sun/moon toggle is gone from the bar.
    expect(find.byIcon(Icons.light_mode), findsNothing);
  });

  testWidgets('Settings tab opens the settings screen and back', (
    tester,
  ) async {
    await tester.pumpWidget(const DiscreteMathApp());
    await tester.enterText(find.byType(TextField), 'p & r');
    await openSettings(tester);
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(find.text('Theme'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.table_chart_outlined));
    await tester.pumpAndSettle();
    // Typed propositions survive the trip.
    expect(find.text('p & r'), findsOneWidget);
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
    await tester.pumpWidget(const DiscreteMathApp());
    await openSettings(tester);
    expect(tester.takeException(), isNull); // no overflow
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
    await tester.pumpWidget(const DiscreteMathApp());
    // Default: T/F everywhere, including the quick-insert buttons.
    expect(find.byTooltip('True'), findsOneWidget);
    expect(find.text('T'), findsWidgets);
    expect(find.text('1'), findsNothing);

    await openSettings(tester);
    await tester.tap(find.text('1 / 0'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.table_chart_outlined));
    await tester.pumpAndSettle();

    expect(find.text('T'), findsNothing);
    expect(find.text('F'), findsNothing);
    expect(find.text('1'), findsWidgets);
    // Constants in headers and summary chips follow the setting too.
    await tester.enterText(find.byType(TextField), 'p & T -> false');
    await tester.pumpAndSettle();
    expect(find.text('p ∧ 1 → 0'), findsOneWidget); // result header
    expect(find.text('p ∧ 1 → 0:  Contingency'), findsOneWidget); // chip
    await tester.enterText(find.byType(TextField), 'p -> q');
    await tester.pumpAndSettle();

    // The True/False buttons now insert 1 and 0.
    await tester.tap(find.byTooltip('True'));
    await tester.pump();
    expect(find.text('p -> q1'), findsOneWidget);
  });

  testWidgets('opens with given settings', (tester) async {
    final settings = AppSettings(themeMode: ThemeMode.dark, useBinary: true);
    addTearDown(settings.dispose);
    await tester.pumpWidget(DiscreteMathApp(settings: settings));
    expect(currentBrightness(tester), Brightness.dark);
    expect(find.text('0'), findsWidgets);
  });
}
