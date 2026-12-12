import 'package:flutter/material.dart';

import 'truth_table_screen.dart';

/// The app's top-level layout: the current screen plus a bottom
/// navigation bar.
///
/// The bar has one page so far (the truth table) and a light/dark toggle.
/// The toggle is an action rather than a page, so tapping it never moves
/// the selection away from the current page.
class HomeShell extends StatelessWidget {
  const HomeShell({super.key, required this.onToggleTheme});

  /// Called with the brightness currently shown when the toggle is tapped.
  final ValueChanged<Brightness> onToggleTheme;

  /// Bar position of the theme toggle (after the page destinations).
  static const _themeToggleIndex = 1;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final isDark = brightness == Brightness.dark;

    return Scaffold(
      body: const TruthTableScreen(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 0,
        onDestinationSelected: (index) {
          if (index == _themeToggleIndex) onToggleTheme(brightness);
        },
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.table_chart_outlined),
            selectedIcon: Icon(Icons.table_chart),
            label: 'Truth Table',
          ),
          // Shows the mode currently in use: sun for light, moon for dark.
          NavigationDestination(
            icon: Icon(isDark ? Icons.dark_mode : Icons.light_mode),
            label: isDark ? 'Dark' : 'Light',
            tooltip: isDark ? 'Switch to light mode' : 'Switch to dark mode',
          ),
        ],
      ),
    );
  }
}
