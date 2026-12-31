import 'package:flutter/material.dart';

import 'ui/models/api_key_store.dart';
import 'ui/models/app_settings.dart';
import 'ui/models/argument_library.dart';
import 'ui/models/notifier_scope.dart';
import 'ui/models/table_library.dart';
import 'ui/screens/home_shell.dart';
import 'ui/theme/app_theme.dart';

Future<void> main() async {
  // Needed before touching platform storage ahead of runApp.
  WidgetsFlutterBinding.ensureInitialized();
  // Read saved data first so the app opens in the chosen theme (no flash
  // of the other one) with the saved items already listed.
  final (settings, library, arguments, apiKey) = await (
    AppSettings.load(),
    TableLibrary.load(),
    ArgumentLibrary.load(),
    ApiKeyStore.load(),
  ).wait;
  runApp(
    DiscreteMathApp(
      settings: settings,
      library: library,
      arguments: arguments,
      apiKey: apiKey,
    ),
  );
}

/// Root widget: provides the settings and saved items, and sets up theming.
class DiscreteMathApp extends StatefulWidget {
  /// Anything not passed defaults to unsaved in-memory data, which keeps
  /// widget tests free of platform storage; [main] passes the saved data.
  const DiscreteMathApp({
    super.key,
    this.settings,
    this.library,
    this.arguments,
    this.apiKey,
  });

  final AppSettings? settings;
  final TableLibrary? library;
  final ArgumentLibrary? arguments;
  final ApiKeyStore? apiKey;

  @override
  State<DiscreteMathApp> createState() => _DiscreteMathAppState();
}

class _DiscreteMathAppState extends State<DiscreteMathApp> {
  late final AppSettings _settings = widget.settings ?? AppSettings();
  late final TableLibrary _library = widget.library ?? TableLibrary();
  late final ArgumentLibrary _arguments = widget.arguments ?? ArgumentLibrary();
  late final ApiKeyStore _apiKey = widget.apiKey ?? ApiKeyStore();

  @override
  void dispose() {
    // Only dispose what this widget created itself.
    if (widget.settings == null) _settings.dispose();
    if (widget.library == null) _library.dispose();
    if (widget.arguments == null) _arguments.dispose();
    if (widget.apiKey == null) _apiKey.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Above MaterialApp so every screen (and dialog) can read them.
    return NotifierScope<AppSettings>(
      notifier: _settings,
      child: NotifierScope<TableLibrary>(
        notifier: _library,
        child: NotifierScope<ArgumentLibrary>(
          notifier: _arguments,
          child: NotifierScope<ApiKeyStore>(
            notifier: _apiKey,
            child: ListenableBuilder(
              listenable: _settings,
              builder: (context, _) => MaterialApp(
                title: 'Propositional Logic Solver',
                debugShowCheckedModeBanner: false,
                theme: AppTheme.light(),
                darkTheme: AppTheme.dark(),
                themeMode: _settings.themeMode,
                builder: (context, child) =>
                    Theme(data: AppTheme.fitDialogs(context), child: child!),
                home: const HomeShell(),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
