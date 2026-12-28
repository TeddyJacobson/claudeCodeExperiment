import 'expression.dart';
import 'truth_table.dart';

/// Whether an argument is valid: the conclusion is true in every case where
/// all the premises are true.
sealed class Validity {
  const Validity();
}

/// The conclusion follows from the premises, so a proof exists.
final class Valid extends Validity {
  const Valid();
}

/// The conclusion does not follow: [counterexample] makes every premise
/// true and the conclusion false.
final class Invalid extends Validity {
  const Invalid(this.counterexample);

  /// A truth value for every variable in the argument, sorted by name.
  final Map<String, bool> counterexample;
}

/// Checks the argument [premises] ∴ [conclusion] with a truth table.
///
/// With no premises, the argument is valid exactly when the conclusion is a
/// tautology. When it is invalid, the counterexample is the first such row
/// of the truth table (the order the Truth Table tab shows).
///
/// Throws an [ArgumentError] if the argument uses more than
/// [TruthTable.maxVariables] variables.
Validity checkValidity(List<Expression> premises, Expression conclusion) {
  final variables = TruthTable.variablesOf([...premises, conclusion]);
  for (final row in TruthTable.allAssignments(variables)) {
    if (!conclusion.evaluate(row) && premises.every((p) => p.evaluate(row))) {
      return Invalid(row);
    }
  }
  return const Valid();
}
