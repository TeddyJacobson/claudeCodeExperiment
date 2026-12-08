import 'package:flutter/material.dart';

import '../theme/truth_colors.dart';

/// A [TextEditingController] that colours T/F constants as the user types:
/// green for True, red for False (see [TruthColors]).
///
/// This makes it obvious that `T` is the constant True and not a variable
/// named T.
class ConstantHighlightingController extends TextEditingController {
  ConstantHighlightingController({super.text});

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    // While an input method is composing (e.g. a phone keyboard mid-word),
    // let Flutter draw its usual underline instead of our colours.
    if (withComposing && value.isComposingRangeValid) {
      return super.buildTextSpan(
        context: context,
        style: style,
        withComposing: withComposing,
      );
    }
    return TruthColors.of(context).highlightConstants(text, style: style);
  }
}
