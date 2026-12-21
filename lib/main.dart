import 'package:flutter/material.dart';

import 'ui/models/app_settings.dart';
import 'ui/models/notifier_scope.dart';
import 'ui/screens/home_shell.dart';
import 'ui/theme/app_theme.dart';

Future<void> main() async {
  // Needed before touching platform storage ahead of runApp.
  WidgetsFlutterBinding.ensureInitialized();
  // Read saved settings first so the app opens in the chosen theme, with
  // no flash of the other one.
  runApp(DiscreteMathApp(settings: await AppSettings.load()));
}

/// Root widget: provides the app settings and sets up theming.
class DiscreteMathApp extends StatefulWidget {
  /// [settings] defaults to unsaved in-memory settings, which keeps widget
  /// tests free of platform storage; [main] passes the saved ones.
  const DiscreteMathApp({super.key, this.settings});

  final AppSettings? settings;

  @override
  State<DiscreteMathApp> createState() => _DiscreteMathAppState();
}

class _DiscreteMathAppState extends State<DiscreteMathApp> {
  late final AppSettings _settings = widget.settings ?? AppSettings();

  @override
  void dispose() {
    // Only dispose settings this widget created itself.
    if (widget.settings == null) _settings.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Above MaterialApp so every screen (and dialog) can read the settings.
    return NotifierScope<AppSettings>(
      notifier: _settings,
      child: ListenableBuilder(
        listenable: _settings,
        builder: (context, _) => MaterialApp(
          title: 'Propositional Logic Solver',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: _settings.themeMode,
          home: const HomeShell(),
        ),
      ),
    );
  }
}
