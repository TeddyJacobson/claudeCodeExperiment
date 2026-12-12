import 'package:flutter/material.dart';

import 'ui/screens/home_shell.dart';
import 'ui/theme/app_theme.dart';

void main() {
  runApp(const DiscreteMathApp());
}

/// Root widget: owns the light/dark choice and sets up theming.
class DiscreteMathApp extends StatefulWidget {
  const DiscreteMathApp({super.key});

  @override
  State<DiscreteMathApp> createState() => _DiscreteMathAppState();
}

class _DiscreteMathAppState extends State<DiscreteMathApp> {
  /// Follows the phone's setting until the user picks a mode themselves.
  ThemeMode _themeMode = ThemeMode.system;

  /// Switches to the opposite of the brightness currently on screen.
  void _toggleTheme(Brightness current) => setState(() {
        _themeMode =
            current == Brightness.dark ? ThemeMode.light : ThemeMode.dark;
      });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Discrete Solver',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: _themeMode,
      home: HomeShell(onToggleTheme: _toggleTheme),
    );
  }
}
