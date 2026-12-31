import 'package:flutter/material.dart';

/// The app's light and dark themes.
///
/// Uses Material 3's monochrome scheme so surfaces are neutral greys (the
/// dark background is a near-black #131313) rather than tinted by a brand
/// colour. Colour is saved for meaning: green and red truth values (see
/// `truth_colors.dart`), and red for errors and anything destructive.
///
/// The font is Noto Sans Mongolian, with Noto Sans Math as a fallback for
/// the logic symbols it lacks. Both are bundled in `assets/fonts` (see
/// pubspec.yaml) so nothing has to be downloaded.
abstract final class AppTheme {
  /// Bundled app font (family names must match pubspec.yaml).
  static const fontFamily = 'Noto Sans Mongolian';

  /// Bundled font for symbols missing from [fontFamily] (¬ ∧ ∨ → ...).
  static const symbolFontFamily = 'Noto Sans Math';

  static ThemeData light() => _build(Brightness.light);

  static ThemeData dark() => _build(Brightness.dark);

  /// The current theme with narrower side margins around dialogs on narrow
  /// phones, so their buttons still fit on one row. Phones at least 384 wide
  /// keep Material's usual margins of 40.
  static ThemeData fitDialogs(BuildContext context) {
    final margin = ((MediaQuery.widthOf(context) - 304) / 2).clamp(16.0, 40.0);
    return Theme.of(context).copyWith(
      dialogTheme: DialogThemeData(
        insetPadding: EdgeInsets.symmetric(horizontal: margin, vertical: 24),
      ),
    );
  }

  static ThemeData _build(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: Colors.grey,
      brightness: brightness,
      dynamicSchemeVariant: DynamicSchemeVariant.monochrome,
    );
    return ThemeData(
      colorScheme: scheme,
      fontFamily: fontFamily,
      fontFamilyFallback: const [symbolFontFamily],
    );
  }
}
