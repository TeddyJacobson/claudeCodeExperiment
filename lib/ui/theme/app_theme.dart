import 'package:flutter/material.dart';

/// The app's light and dark themes.
///
/// Uses Material 3's monochrome scheme so surfaces are neutral greys (the
/// dark theme is a classic near-black #121212-style background) rather than
/// tinted by a brand colour. Colour is saved for meaning: green/red truth
/// values (see `truth_colors.dart`) and highlighted table columns.
abstract final class AppTheme {
  static ThemeData light() => _build(Brightness.light);

  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: Colors.grey,
      brightness: brightness,
      dynamicSchemeVariant: DynamicSchemeVariant.monochrome,
    );
    return ThemeData(colorScheme: scheme);
  }
}
