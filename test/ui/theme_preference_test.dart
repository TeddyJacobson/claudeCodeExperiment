import 'package:discrete_math_solver/main.dart';
import 'package:discrete_math_solver/ui/screens/truth_table_screen.dart';
import 'package:discrete_math_solver/ui/theme/theme_preference.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('nothing saved means follow the phone', () async {
    SharedPreferences.setMockInitialValues({});
    expect(await ThemePreference.load(), ThemeMode.system);
  });

  test('saved choice round-trips', () async {
    SharedPreferences.setMockInitialValues({});
    await ThemePreference.save(ThemeMode.dark);
    expect(await ThemePreference.load(), ThemeMode.dark);
    await ThemePreference.save(ThemeMode.light);
    expect(await ThemePreference.load(), ThemeMode.light);
    await ThemePreference.save(ThemeMode.system);
    expect(await ThemePreference.load(), ThemeMode.system);
  });

  test('unknown stored value falls back to system', () async {
    SharedPreferences.setMockInitialValues({'theme_mode': 'purple'});
    expect(await ThemePreference.load(), ThemeMode.system);
  });

  testWidgets('toggling saves, and the next launch opens in that theme', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    // Light phone; the user switches to dark.
    await tester.pumpWidget(
      const DiscreteMathApp(onThemeModeChanged: ThemePreference.save),
    );
    await tester.tap(find.byIcon(Icons.light_mode));
    await tester.pumpAndSettle();

    // "Relaunch" with whatever was saved.
    final saved = await ThemePreference.load();
    expect(saved, ThemeMode.dark);
    await tester.pumpWidget(const SizedBox()); // tear down the old app
    await tester.pumpWidget(DiscreteMathApp(initialThemeMode: saved));
    final screen = tester.element(find.byType(TruthTableScreen));
    expect(Theme.of(screen).brightness, Brightness.dark);
    expect(find.byIcon(Icons.dark_mode), findsOneWidget);
  });
}
