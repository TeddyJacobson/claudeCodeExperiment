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
      : controller = ConstantHighlightingController(text: text);

  /// Colours T/F constants in the field as they are typed.
  final ConstantHighlightingController controller;
  final FocusNode focusNode = FocusNode();

  /// The parsed proposition, or null if the field is blank or invalid.
  Expression? expression;

  /// Parse error to show under the field, or null if there is none.
  String? error;

  bool get isBlank => controller.text.trim().isEmpty;

  /// Re-parses the current text, updating [expression] and [error].
  void parse() {
    expression = null;
    error = null;
    if (isBlank) return;
    try {
      expression = parseProposition(controller.text);
    } on ParseException catch (e) {
      error = e.toString();
    }
  }

  void dispose() {
    controller.dispose();
    focusNode.dispose();
  }
}
