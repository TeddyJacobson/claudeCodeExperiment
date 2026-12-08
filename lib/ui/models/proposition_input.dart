import 'package:flutter/widgets.dart';

import '../../logic/expression.dart';
import '../../logic/parse_exception.dart';
import '../../logic/parser.dart';
import '../utils/constant_highlighting_controller.dart';

/// One proposition the user is editing, with its own text field state and
/// the result of parsing it.
///
/// The screen keeps a list of these; each one is shown as its own field.
class PropositionInput {
  PropositionInput([String text = ''])
      : controller = ConstantHighlightingController(text: text) {
    parseIfChanged();
  }

  /// Colours T/F constants in the field as they are typed.
  final ConstantHighlightingController controller;
  final FocusNode focusNode = FocusNode();

  /// The parsed proposition, or null if the field is blank or invalid.
  Expression? expression;

  /// Parse error to show under the field, or null if there is none.
  String? error;

  /// The text [expression] and [error] were computed from.
  String? _parsedText;

  /// Re-parses if the text changed since last time, updating [expression]
  /// and [error]. Returns whether anything was re-parsed.
  ///
  /// The controller also notifies on cursor moves, so this check avoids
  /// rebuilding the whole truth table when only the selection changed.
  bool parseIfChanged() {
    final text = controller.text;
    if (text == _parsedText) return false;
    _parsedText = text;
    expression = null;
    error = null;
    if (text.trim().isEmpty) return true;
    try {
      expression = parseProposition(text);
    } on ParseException catch (e) {
      error = e.toString();
    }
    return true;
  }

  void dispose() {
    controller.dispose();
    focusNode.dispose();
  }
}
