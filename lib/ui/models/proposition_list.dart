import 'package:flutter/widgets.dart';

import '../../logic/expression.dart';
import '../utils/text_editing.dart';
import 'proposition_input.dart';

/// The growable list of proposition fields an editor shows (the truth
/// table's propositions, an argument's premises), plus which field the
/// symbol buttons type into.
///
/// [onChanged] fires whenever a field is added or removed, or a field's
/// parse result changes; the owning screen rebuilds then.
class PropositionList {
  /// Starts with one field per text, or a single blank field.
  ///
  /// [onChanged] is not called for these first fields, so the owner can
  /// create the list in initState before its own state is ready.
  PropositionList({required this.onChanged, List<String> texts = const []}) {
    for (final text in texts.isEmpty ? const [''] : texts) {
      inputs.add(PropositionInput(text));
      track(inputs.last);
    }
  }

  final VoidCallback onChanged;

  /// The fields, in display order. Never empty.
  final List<PropositionInput> inputs = [];

  /// The field the symbol buttons insert into: the one most recently
  /// focused (see [track]). It stays set after focus leaves, so a button
  /// tap still knows where to go.
  PropositionInput? _active;

  /// The text of every field, in order.
  List<String> get texts => [for (final input in inputs) input.controller.text];

  /// Every field that currently parses, in order.
  List<Expression> get expressions => [
    for (final input in inputs)
      if (input.expression != null) input.expression!,
  ];

  /// Makes [input] report parse changes through [onChanged] and become the
  /// symbol target when focused. Fields in [inputs] are tracked already;
  /// call this for related fields outside the list (e.g. a conclusion).
  void track(PropositionInput input) {
    input.controller.addListener(() {
      if (input.parseIfChanged()) onChanged();
    });
    input.focusNode.addListener(() {
      if (input.focusNode.hasFocus) _active = input;
    });
  }

  /// Adds a field at [index] (default: the end), focusing it if [focus].
  void add({String text = '', int? index, bool focus = true}) {
    final input = PropositionInput(text);
    track(input);
    inputs.insert(index ?? inputs.length, input);
    onChanged();
    if (focus) {
      // The field only exists after the next frame is built.
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => input.focusNode.requestFocus(),
      );
    }
  }

  /// Removes [input]; the last remaining field is cleared instead.
  void remove(PropositionInput input) {
    if (inputs.length == 1) {
      input.controller.clear();
      return;
    }
    inputs.remove(input);
    if (_active == input) _active = null;
    onChanged();
    // Dispose after the frame so the removed TextField is gone first.
    WidgetsBinding.instance.addPostFrameCallback((_) => input.dispose());
  }

  /// Inserts [symbol] into the active field (or the last one in the list).
  void insertSymbol(String symbol) {
    final target = _active ?? inputs.last;
    target.controller.insertAtSelection(symbol);
    target.focusNode.requestFocus();
  }

  /// Disposes every field in the list (not other [track]ed ones).
  void dispose() {
    for (final input in inputs) {
      input.dispose();
    }
  }
}
