import 'package:flutter/material.dart';

import '../../logic/lexer.dart';

/// The app-wide colours for True (green) and False (red).
///
/// Used everywhere a truth value or a T/F constant is shown (table cells,
/// symbol buttons, proposition fields) so users learn that T and F are
/// special constants, not ordinary variables.
class TruthColors {
  const TruthColors({required this.trueColor, required this.falseColor});

  /// Colours tuned for the current light/dark theme.
  factory TruthColors.of(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return TruthColors(
      trueColor: dark ? Colors.green.shade300 : Colors.green.shade700,
      falseColor: theme.colorScheme.error,
    );
  }

  final Color trueColor;
  final Color falseColor;

  Color colorFor(bool value) => value ? trueColor : falseColor;

  /// Style for a constant: coloured, and bold so it still stands out for
  /// people who cannot tell red from green.
  TextStyle constantStyle(bool value, [TextStyle? base]) =>
      (base ?? const TextStyle()).copyWith(
        color: colorFor(value),
        fontWeight: FontWeight.bold,
      );

  /// Splits [text] into spans where every T/F constant gets
  /// [constantStyle] and everything else keeps [style].
  TextSpan highlightConstants(String text, {TextStyle? style}) {
    final children = <TextSpan>[];
    var position = 0;
    for (final constant in findConstants(text)) {
      if (constant.start > position) {
        children.add(TextSpan(text: text.substring(position, constant.start)));
      }
      children.add(TextSpan(
        text: text.substring(constant.start, constant.end),
        style: constantStyle(constant.value),
      ));
      position = constant.end;
    }
    if (position < text.length) {
      children.add(TextSpan(text: text.substring(position)));
    }
    return TextSpan(style: style, children: children);
  }
}
