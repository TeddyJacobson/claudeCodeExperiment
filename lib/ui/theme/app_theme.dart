import 'package:flutter/material.dart';

/// The app's light and dark themes.
///
/// Uses Material 3's monochrome scheme so surfaces are neutral greys (the
/// dark background is a near-black #131313) rather than
/// tinted by a brand colour. Colour is saved for meaning: green/red truth
/// values (see `truth_colors.dart`) and highlighted table columns.
///
/// The font is Noto Sans Mongolian, bundled in `assets/fonts` (see
/// pubspec.yaml) so it never has to be downloaded.
abstract final class AppTheme {
  /// Bundled app font (must match the family name in pubspec.yaml).
  static const fontFamily = 'Noto Sans Mongolian';

  static ThemeData light() => _build(Brightness.light);

  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: Colors.grey,
      brightness: brightness,
      dynamicSchemeVariant: DynamicSchemeVariant.monochrome,
    );
    return ThemeData(colorScheme: scheme, fontFamily: fontFamily);
  }
}
