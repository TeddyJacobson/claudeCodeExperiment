import 'package:flutter/widgets.dart';

/// Helpers for editing text programmatically.
extension TextEditingControllerInsert on TextEditingController {
  /// Replaces the current selection (or inserts at the cursor) with [text]
  /// and puts the cursor just after it.
  ///
  /// If the field has never been focused there is no valid selection, so the
  /// text is appended to the end instead.
  void insertAtSelection(String text) {
    final current = value;
    final selection = current.selection;
    final start = selection.isValid ? selection.start : current.text.length;
    final end = selection.isValid ? selection.end : current.text.length;
    value = current.copyWith(
      text: current.text.replaceRange(start, end, text),
      selection: TextSelection.collapsed(offset: start + text.length),
      composing: TextRange.empty,
    );
  }
}
