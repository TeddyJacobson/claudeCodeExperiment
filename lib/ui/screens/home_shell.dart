import 'package:flutter/material.dart';

import '../models/app_settings.dart';
import '../models/argument_library.dart';
import '../models/saved_argument.dart';
import '../models/saved_table.dart';
import '../models/table_library.dart';
import '../widgets/tutorial_popup.dart';
import 'argument_screen.dart';
import 'saved_list_screen.dart';
import 'settings_screen.dart';
import 'truth_table_screen.dart';

/// The app's top-level layout: the current page plus a bottom navigation
/// bar (Truth Table, Direct Proof, Settings). The first time the app opens,
/// a tutorial goes through the tabs.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _page = 0;
  int _tutorialStep = 0;

  /// Moves to a step of the tutorial, showing the tab it is about.
  void _showStep(int step) => setState(() {
    _tutorialStep = step;
    _page = TutorialPopup.tabFor(step);
  });

  void _endTutorial() {
    AppSettings.read(context).markTutorialSeen();
    setState(() => _page = 0);
  }

  @override
  Widget build(BuildContext context) {
    final inTutorial = !AppSettings.of(context).tutorialSeen;
    // IndexedStack keeps each tab alive (e.g. the list's scroll position)
    // while the other one is shown.
    final pages = IndexedStack(
      index: _page,
      children: [
        SavedListScreen<SavedTable, TableLibrary>(
          title: 'Truth Table Generator',
          editorBuilder: (table) => TruthTableScreen(table: table),
        ),
        SavedListScreen<SavedArgument, ArgumentLibrary>(
          title: 'Direct Proof Solver',
          editorBuilder: (argument) => ArgumentScreen(argument: argument),
        ),
        const SettingsScreen(),
      ],
    );
    return PopScope(
      // The phone's back button goes back a step.
      canPop: !inTutorial || _tutorialStep == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _showStep(_tutorialStep - 1);
      },
      child: Scaffold(
        body: Stack(
          children: [
            ExcludeFocus(excluding: inTutorial, child: pages),
            if (inTutorial)
              TutorialPopup(
                step: _tutorialStep,
                onNext: () => _tutorialStep + 1 < TutorialPopup.stepCount
                    ? _showStep(_tutorialStep + 1)
                    : _endTutorial(),
                onSkip: _endTutorial,
              ),
          ],
        ),
        bottomNavigationBar: IgnorePointer(
          ignoring: inTutorial,
          child: NavigationBar(
            selectedIndex: _page,
            onDestinationSelected: (index) => setState(() => _page = index),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.table_chart_outlined),
                selectedIcon: Icon(Icons.table_chart),
                label: 'Truth Table',
              ),
              NavigationDestination(
                icon: Icon(Icons.fact_check_outlined),
                selectedIcon: Icon(Icons.fact_check),
                label: 'Direct Proof',
              ),
              NavigationDestination(
                icon: Icon(Icons.settings_outlined),
                selectedIcon: Icon(Icons.settings),
                label: 'Settings',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
