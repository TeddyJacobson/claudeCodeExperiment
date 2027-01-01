import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../logic/proof_search.dart';
import 'device_storage.dart';
import 'notifier_scope.dart';

/// The user's app-wide choices (Settings screen), saved on the device.
///
/// Widgets read it with [AppSettings.of], which also rebuilds them when a
/// setting changes.
class AppSettings extends ChangeNotifier {
  /// In-memory settings that are not saved (the default for tests).
  AppSettings({
    this._themeMode = ThemeMode.system,
    this._useBinary = false,
    this._aiEnabled = false,
    this._explainProofs = false,
    this._claudeProofs = false,
    this._searchLimit = defaultSearchLimit,
    this._tutorialSeen = true,
  });

  /// The app's settings (provided by a [NotifierScope] at the root).
  static AppSettings of(BuildContext context) =>
      NotifierScope.of<AppSettings>(context);

  /// Like [of], but without rebuilding on changes (for event handlers).
  static AppSettings read(BuildContext context) =>
      NotifierScope.read<AppSettings>(context);

  // Storage keys. 'theme_mode' holds 'light' or 'dark'; nothing stored
  // means the user never chose, so the app follows the phone.
  static const _themeKey = 'theme_mode';
  static const _binaryKey = 'use_binary';
  static const _aiKey = 'ai_enabled';
  static const _explainKey = 'ai_explain_proofs';
  static const _claudeProofsKey = 'ai_claude_proofs';
  static const _searchLimitKey = 'search_formulas';
  static const _tutorialKey = 'tutorial_seen';

  /// The choices for [searchLimit].
  static const searchLimitOptions = [
    1000,
    2500,
    defaultSearchLimit,
    10000,
    20000,
  ];

  /// Where changes are saved; null means they are kept in memory only.
  SharedPreferences? _prefs;

  /// Reads the saved settings, and saves every later change (or uses
  /// unsaved defaults if device storage can't be opened).
  static Future<AppSettings> load() async {
    final prefs = await openDeviceStorage();
    if (prefs == null) return AppSettings();
    final themeMode = switch (prefs.getString(_themeKey)) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    final searchLimit = prefs.getInt(_searchLimitKey);
    return AppSettings(
      themeMode: themeMode,
      useBinary: prefs.getBool(_binaryKey) ?? false,
      aiEnabled: prefs.getBool(_aiKey) ?? false,
      explainProofs: prefs.getBool(_explainKey) ?? false,
      claudeProofs: prefs.getBool(_claudeProofsKey) ?? false,
      searchLimit: searchLimitOptions.contains(searchLimit)
          ? searchLimit!
          : defaultSearchLimit,
      tutorialSeen: prefs.getBool(_tutorialKey) ?? false,
    ).._prefs = prefs;
  }

  ThemeMode _themeMode;
  bool _useBinary;
  bool _aiEnabled;
  bool _explainProofs;
  bool _claudeProofs;
  int _searchLimit;
  bool _tutorialSeen;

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

  /// Show truth values as 1/0 instead of T/F (table values and headers,
  /// result labels, and the True/False symbol buttons).
  bool get useBinary => _useBinary;
  set useBinary(bool value) {
    if (value == _useBinary) return;
    _useBinary = value;
    notifyListeners();
    _prefs?.setBool(_binaryKey, value);
  }

  /// Offer the features that use Claude. Off until the user opts in.
  bool get aiEnabled => _aiEnabled;
  set aiEnabled(bool value) {
    if (value == _aiEnabled) return;
    _aiEnabled = value;
    notifyListeners();
    _prefs?.setBool(_aiKey, value);
  }

  /// Offer Claude's explanations of proofs. Remembered while [aiEnabled] is
  /// off, but only takes effect with it on: see [showExplanations].
  bool get explainProofs => _explainProofs;
  set explainProofs(bool value) {
    if (value == _explainProofs) return;
    _explainProofs = value;
    notifyListeners();
    _prefs?.setBool(_explainKey, value);
  }

  bool get showExplanations => _aiEnabled && _explainProofs;

  /// Have Claude write proofs instead of the app's own search. Like
  /// [explainProofs], only takes effect with AI on: see [proveWithClaude].
  bool get claudeProofs => _claudeProofs;
  set claudeProofs(bool value) {
    if (value == _claudeProofs) return;
    _claudeProofs = value;
    notifyListeners();
    _prefs?.setBool(_claudeProofsKey, value);
  }

  bool get proveWithClaude => _aiEnabled && _claudeProofs;

  /// How many formulas the proof search tries before giving up: one of
  /// [searchLimitOptions].
  int get searchLimit => _searchLimit;
  set searchLimit(int value) {
    if (value == _searchLimit) return;
    _searchLimit = value;
    notifyListeners();
    _prefs?.setInt(_searchLimitKey, value);
  }

  /// Whether the user has finished or skipped the tutorial. It is only shown
  /// if that can be saved, or it would come back at every launch.
  bool get tutorialSeen => _tutorialSeen;
  void markTutorialSeen() {
    if (_tutorialSeen) return;
    _tutorialSeen = true;
    notifyListeners();
    _prefs?.setBool(_tutorialKey, true);
  }
}
