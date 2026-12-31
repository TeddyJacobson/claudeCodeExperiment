import 'package:discrete_math_solver/main.dart';
import 'package:discrete_math_solver/ui/models/app_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

void main() {
  /// Opens the app with whatever is saved on the (mock) device.
  Future<void> launch(WidgetTester tester) async {
    usePhoneScreen(tester);
    final settings = await AppSettings.load();
    addTearDown(settings.dispose);
    await tester.pumpWidget(
      DiscreteMathApp(key: UniqueKey(), settings: settings),
    );
    await tester.pumpAndSettle();
  }

  int selectedTab(WidgetTester tester) =>
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;

  /// The popup's arrow is right above the tab labelled [label].
  void expectPointsAt(WidgetTester tester, String label) {
    final tab = find.widgetWithText(NavigationDestination, label);
    final arrow = tester.getRect(find.byKey(const Key('tutorial arrow')));
    expect(arrow.center.dx, closeTo(tester.getCenter(tab).dx, 1));
    expect(arrow.bottom, lessThanOrEqualTo(tester.getTopLeft(tab).dy));
  }

  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('goes through the tabs on first open only', (tester) async {
    await launch(tester);
    expect(find.text('Welcome!'), findsOneWidget);
    expect(find.byKey(const Key('tutorial arrow')), findsNothing);
    expect(selectedTab(tester), 0);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(selectedTab(tester), 0);
    expectPointsAt(tester, 'Truth Table');
    expect(find.textContaining('250 characters'), findsOneWidget);
    expect(find.textContaining('12 variables'), findsOneWidget);

    // The page and tabs behind can't be used yet.
    await tester.tap(find.text('Create new').first, warnIfMissed: false);
    await tester.tap(find.byIcon(Icons.settings_outlined), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.text('2 of 4'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(selectedTab(tester), 1);
    expectPointsAt(tester, 'Direct Proof');
    expect(find.textContaining('stops after 1 minute'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(selectedTab(tester), 2);
    expectPointsAt(tester, 'Settings');
    expect(find.textContaining('off to begin with'), findsOneWidget);
    expect(find.textContaining('delete all your saved'), findsOneWidget);
    expect(find.text('Skip'), findsNothing);

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('4 of 4'), findsNothing);
    expect(selectedTab(tester), 0);
    await tester.tap(find.text('Create new').first);
    await tester.pumpAndSettle();
    expect(find.text('Untitled'), findsOneWidget);

    await launch(tester);
    expect(find.text('1 of 4'), findsNothing);
  });

  testWidgets('can be skipped for good', (tester) async {
    await launch(tester);
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(find.text('1 of 4'), findsNothing);
    await launch(tester);
    expect(find.text('1 of 4'), findsNothing);
  });

  testWidgets('comes back if the app is closed part-way', (tester) async {
    await launch(tester);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await launch(tester);
    expect(find.text('1 of 4'), findsOneWidget);
  });

  testWidgets("the phone's back button goes back a step", (tester) async {
    await launch(tester);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('1 of 4'), findsOneWidget);
  });

  testWidgets('fits with a very large font', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await launch(tester);
    for (var step = 1; step < 4; step++) {
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
    expect(find.text('Done').hitTestable(), findsOneWidget);
  });
}
