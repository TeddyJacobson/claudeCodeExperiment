import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The user's app-wide choices (Settings screen), saved on the device.
///
/// Widgets read it with [AppSettingsScope.of], which also rebuilds them
/// when a setting changes.
class AppSettings extends ChangeNotifier {
  /// In-memory settings that are not saved (the default for tests).
  AppSettings({this._themeMode = ThemeMode.system, this._useBinary = false});

  // Storage keys. 'theme_mode' holds 'light' or 'dark'; nothing stored
  // means the user never chose, so the app follows the phone.
  static const _themeKey = 'theme_mode';
  static const _binaryKey = 'use_binary';

  /// Where changes are saved; null means they are kept in memory only.
  SharedPreferences? _prefs;

  /// Reads the saved settings, and saves every later change.
  ///
  /// If device storage can't be opened the defaults are used (unsaved):
  /// a storage problem must never stop the app from starting.
  static Future<AppSettings> load() async {
    final SharedPreferences prefs;
    try {
      prefs = await SharedPreferences.getInstance();
    } catch (_) {
      return AppSettings();
    }
    final themeMode = switch (prefs.getString(_themeKey)) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    return AppSettings(
      themeMode: themeMode,
      useBinary: prefs.getBool(_binaryKey) ?? false,
    ).._prefs = prefs;
  }

  ThemeMode _themeMode;
  bool _useBinary;

  /// Light, dark, or follow the phone (until the user picks one).
  ThemeMode get themeMode => _themeMode;
  set themeMode(ThemeMode mode) {
    if (mode == _themeMode) return;
    _themeMode = mode;
    notifyListeners();
    if (mode == ThemeMode.system) {
      _prefs?.remove(_themeKey);
    } else {
      _prefs?.setString(_themeKey, mode.name);
    }
  }

  /// Show truth values as 1/0 instead of T/F (table and symbol buttons).
  bool get useBinary => _useBinary;
  set useBinary(bool value) {
    if (value == _useBinary) return;
    _useBinary = value;
    notifyListeners();
    _prefs?.setBool(_binaryKey, value);
  }
}

/// Makes [AppSettings] available to every widget below it.
class AppSettingsScope extends InheritedNotifier<AppSettings> {
  const AppSettingsScope({
    super.key,
    required AppSettings settings,
    required super.child,
  }) : super(notifier: settings);

  /// The nearest settings; the caller rebuilds whenever they change.
  static AppSettings of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppSettingsScope>()!.notifier!;
}
