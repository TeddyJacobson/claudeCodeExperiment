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

  /// Splits [text] into spans where every T/F constant is coloured, and
  /// everything else keeps [style]. Constants are also bold so they still
  /// stand out for people who cannot tell red from green.
  ///
  /// With [binary], each constant is shown as 1 or 0 whatever its spelling
  /// (T, true, 1...). Display only: never use it on text the user edits.
  TextSpan highlightConstants(
    String text, {
    TextStyle? style,
    bool binary = false,
  }) {
    final children = <TextSpan>[];
    var position = 0;
    for (final constant in findConstants(text)) {
      if (constant.start > position) {
        children.add(TextSpan(text: text.substring(position, constant.start)));
      }
      children.add(
        TextSpan(
          text: binary
              ? (constant.value ? '1' : '0')
              : text.substring(constant.start, constant.end),
          style: TextStyle(
            color: constant.value ? trueColor : falseColor,
            fontWeight: FontWeight.bold,
          ),
        ),
      );
      position = constant.end;
    }
    if (position < text.length) {
      children.add(TextSpan(text: text.substring(position)));
    }
    return TextSpan(style: style, children: children);
  }
}
