import 'package:flutter/material.dart';

import '../models/argument_library.dart';
import '../models/saved_argument.dart';
import '../models/saved_table.dart';
import '../models/table_library.dart';
import 'argument_screen.dart';
import 'saved_list_screen.dart';
import 'settings_screen.dart';
import 'truth_table_screen.dart';

/// The app's top-level layout: the current page plus a bottom navigation
/// bar (Truth Table, Valid Argument, Settings).
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // IndexedStack keeps each tab alive (e.g. the list's scroll position)
      // while the other one is shown.
      body: IndexedStack(
        index: _page,
        children: [
          SavedListScreen<SavedTable, TableLibrary>(
            title: 'Truth Table Generator',
            editorBuilder: (table) => TruthTableScreen(table: table),
          ),
          SavedListScreen<SavedArgument, ArgumentLibrary>(
            title: 'Valid Argument Solver',
            editorBuilder: (argument) => ArgumentScreen(argument: argument),
          ),
          const SettingsScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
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
            label: 'Valid Argument',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
