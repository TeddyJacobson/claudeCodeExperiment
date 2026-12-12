import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Saves and restores the user's light/dark choice on the device.
///
/// Stored as 'light' or 'dark'; nothing stored means the user never chose,
/// so the app follows the phone's setting ([ThemeMode.system]).
class ThemePreference {
  ThemePreference._();

  static const _key = 'theme_mode';

  /// The saved mode, or [ThemeMode.system] if none (or unreadable).
  static Future<ThemeMode> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return switch (prefs.getString(_key)) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };
    } catch (_) {
      // Storage failing must never stop the app from opening.
      return ThemeMode.system;
    }
  }

  /// Remembers [mode] for the next launch.
  static Future<void> save(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    if (mode == ThemeMode.system) {
      await prefs.remove(_key);
    } else {
      await prefs.setString(_key, mode.name);
    }
  }
}
