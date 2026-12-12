import 'package:discrete_math_solver/main.dart';
import 'package:discrete_math_solver/ui/screens/truth_table_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Brightness currentBrightness(WidgetTester tester) =>
    Theme.of(tester.element(find.byType(TruthTableScreen))).brightness;

void main() {
  testWidgets('bottom bar opens on the truth table', (tester) async {
    await tester.pumpWidget(const DiscreteMathApp());
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Truth Table Generator'), findsOneWidget); // app bar
    expect(find.text('Truth Table'), findsOneWidget); // nav bar label
    expect(find.byType(TruthTableScreen), findsOneWidget);
  });

  testWidgets('theme toggle flips light/dark and its sun/moon icon', (
    tester,
  ) async {
    // Tests start with the platform in light mode.
    await tester.pumpWidget(const DiscreteMathApp());
    expect(currentBrightness(tester), Brightness.light);
    expect(find.byIcon(Icons.light_mode), findsOneWidget);

    await tester.tap(find.byIcon(Icons.light_mode));
    await tester.pumpAndSettle();
    expect(currentBrightness(tester), Brightness.dark);
    expect(find.byIcon(Icons.dark_mode), findsOneWidget);
    expect(find.byIcon(Icons.light_mode), findsNothing);

    await tester.tap(find.byIcon(Icons.dark_mode));
    await tester.pumpAndSettle();
    expect(currentBrightness(tester), Brightness.light);

    // The toggle is an action, not a page: the table stays selected.
    final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(bar.selectedIndex, 0);
  });

  testWidgets('starts in dark mode when the phone is in dark mode', (
    tester,
  ) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await tester.pumpWidget(const DiscreteMathApp());
    expect(currentBrightness(tester), Brightness.dark);
    expect(find.byIcon(Icons.dark_mode), findsOneWidget);
  });
}
