import 'package:flutter/material.dart';

import 'ui/screens/home_shell.dart';
import 'ui/theme/app_theme.dart';
import 'ui/theme/theme_preference.dart';

Future<void> main() async {
  // Needed before touching platform storage ahead of runApp.
  WidgetsFlutterBinding.ensureInitialized();
  // Read the saved choice first so the app opens in it, with no flash of
  // the other theme.
  final savedMode = await ThemePreference.load();
  runApp(
    DiscreteMathApp(
      initialThemeMode: savedMode,
      onThemeModeChanged: ThemePreference.save,
    ),
  );
}

/// Root widget: owns the light/dark choice and sets up theming.
///
/// It does not save the choice itself; [onThemeModeChanged] lets [main]
/// persist it, which keeps widget tests free of platform storage.
class DiscreteMathApp extends StatefulWidget {
  const DiscreteMathApp({
    super.key,
    this.initialThemeMode = ThemeMode.system,
    this.onThemeModeChanged,
  });

  /// Theme to open in (the saved choice, or follow the phone).
  final ThemeMode initialThemeMode;

  /// Called whenever the user switches theme, e.g. to persist it.
  final void Function(ThemeMode mode)? onThemeModeChanged;

  @override
  State<DiscreteMathApp> createState() => _DiscreteMathAppState();
}

class _DiscreteMathAppState extends State<DiscreteMathApp> {
  /// Current mode; starts as the saved choice (or follows the phone).
  late ThemeMode _themeMode = widget.initialThemeMode;

  /// Switches to the opposite of the brightness currently on screen.
  void _toggleTheme(Brightness current) {
    setState(() {
      _themeMode = current == Brightness.dark
          ? ThemeMode.light
          : ThemeMode.dark;
    });
    widget.onThemeModeChanged?.call(_themeMode);
  }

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
