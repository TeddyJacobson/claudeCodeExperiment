import 'package:discrete_math_solver/main.dart';
import 'package:discrete_math_solver/ui/models/app_settings.dart';
import 'package:discrete_math_solver/ui/screens/settings_screen.dart';
import 'package:discrete_math_solver/ui/screens/truth_table_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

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
    expect(find.text('Dark mode'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.table_chart_outlined));
    await tester.pumpAndSettle();
    // Typed propositions survive the trip.
    expect(find.text('p & r'), findsOneWidget);
  });

  testWidgets('dark mode switch flips the theme', (tester) async {
    // Tests start with the platform in light mode.
    await tester.pumpWidget(const DiscreteMathApp());
    await openSettings(tester);
    expect(currentBrightness(tester), Brightness.light);
    expect(find.text("Following your phone's setting"), findsOneWidget);

    await tester.tap(find.text('Dark mode'));
    await tester.pumpAndSettle();
    expect(currentBrightness(tester), Brightness.dark);
    expect(find.text("Following your phone's setting"), findsNothing);

    await tester.tap(find.text('Dark mode'));
    await tester.pumpAndSettle();
    expect(currentBrightness(tester), Brightness.light);
  });

  testWidgets('starts in dark mode when the phone is in dark mode', (
    tester,
  ) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await tester.pumpWidget(const DiscreteMathApp());
    expect(currentBrightness(tester), Brightness.dark);
    await openSettings(tester);
    final toggle = tester.widget<SwitchListTile>(find.byType(SwitchListTile));
    expect(toggle.value, isTrue);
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
