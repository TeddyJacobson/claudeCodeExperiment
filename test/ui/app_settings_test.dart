import 'package:discrete_math_solver/ui/models/app_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('nothing saved: follow the phone, show T/F, AI off', () async {
    SharedPreferences.setMockInitialValues({});
    final settings = await AppSettings.load();
    expect(settings.themeMode, ThemeMode.system);
    expect(settings.useBinary, isFalse);
    expect(settings.aiEnabled, isFalse);
    expect(settings.explainProofs, isFalse);
    expect(settings.claudeProofs, isFalse);
  });

  test('changes are saved and restored on the next load', () async {
    SharedPreferences.setMockInitialValues({});
    final settings = await AppSettings.load()
      ..themeMode = ThemeMode.dark
      ..useBinary = true
      ..aiEnabled = true
      ..explainProofs = true
      ..claudeProofs = true;
    var reloaded = await AppSettings.load();
    expect(reloaded.themeMode, ThemeMode.dark);
    expect(reloaded.useBinary, isTrue);
    expect(reloaded.aiEnabled, isTrue);
    expect(reloaded.explainProofs, isTrue);
    expect(reloaded.claudeProofs, isTrue);

    settings
      ..themeMode = ThemeMode.light
      ..useBinary = false;
    reloaded = await AppSettings.load();
    expect(reloaded.themeMode, ThemeMode.light);
    expect(reloaded.useBinary, isFalse);
  });

  test('theme saved by the earlier version still loads', () async {
    SharedPreferences.setMockInitialValues({'theme_mode': 'dark'});
    expect((await AppSettings.load()).themeMode, ThemeMode.dark);
  });

  test('unknown stored theme falls back to following the phone', () async {
    SharedPreferences.setMockInitialValues({'theme_mode': 'purple'});
    expect((await AppSettings.load()).themeMode, ThemeMode.system);
  });

  test('listeners hear changes, but not no-op sets', () {
    final settings = AppSettings();
    var calls = 0;
    settings.addListener(() => calls++);
    settings.useBinary = false; // unchanged
    expect(calls, 0);
    settings.useBinary = true;
    settings.themeMode = ThemeMode.dark;
    expect(calls, 2);
  });
}
