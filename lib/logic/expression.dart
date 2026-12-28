/// Abstract syntax tree (AST) for propositional logic expressions.
///
/// Every proposition the user types is parsed into a tree of [Expression]
/// nodes. The tree can evaluate itself under a truth assignment, list the
/// variables it uses, and print itself back using standard logic symbols with
/// only the parentheses that are actually needed.
library;

/// Binding strength of each operator, from loosest to tightest.
///
/// A higher number binds more tightly, e.g. `p ∨ q ∧ r` means `p ∨ (q ∧ r)`
/// because [Precedence.and] > [Precedence.or].
abstract final class Precedence {
  static const int iff = 1;
  static const int implies = 2;
  static const int xor = 3;
  static const int or = 4;
  static const int and = 5;
  static const int not = 6;

  /// Variables and constants never need parentheses.
  static const int atom = 7;
}

/// The binary connectives supported by the app.
enum BinaryOperator {
  and('∧', Precedence.and),

  /// Sheffer stroke: `p ↑ q` is `¬(p ∧ q)`. Shares ∧'s precedence but is not
  /// associative, so chains are always printed with parentheses.
  nand('↑', Precedence.and, chainable: false),
  or('∨', Precedence.or),
  xor('⊕', Precedence.xor),
  implies('→', Precedence.implies, rightAssociative: true),
  iff('↔', Precedence.iff);

  const BinaryOperator(
    this.symbol,
    this.precedence, {
    this.rightAssociative = false,
    this.chainable = true,
  });

  /// Unicode symbol used when displaying the operator.
  final String symbol;

  /// How tightly the operator binds (see [Precedence]).
  final int precedence;

  /// `p → q → r` groups as `p → (q → r)`; every other operator groups left.
  final bool rightAssociative;

  /// Whether `a op b op c` may be printed without parentheses (grouped in the
  /// operator's associative direction). False for ↑, where `p ↑ q ↑ r` reads
  /// ambiguously.
  final bool chainable;

  /// Applies the connective's truth function.
  bool apply(bool a, bool b) => switch (this) {
    BinaryOperator.and => a && b,
    BinaryOperator.nand => !(a && b),
    BinaryOperator.or => a || b,
    BinaryOperator.xor => a != b,
    BinaryOperator.implies => !a || b,
    BinaryOperator.iff => a == b,
  };
}

/// Base class for every node in a proposition's syntax tree.
///
/// The class is `sealed` so `switch` statements over expressions are checked
/// for exhaustiveness by the compiler.
sealed class Expression {
  const Expression();

  /// Evaluates the expression, looking up each variable in [assignment].
  ///
  /// Throws a [StateError] if a variable is missing from [assignment].
  bool evaluate(Map<String, bool> assignment);

  /// Precedence of this node's top-level operator, used when printing.
  int get precedence;

  /// The atomic propositions (variable names) used in this expression.
  Set<String> get variables {
    final result = <String>{};
    _collectVariables(result);
    return result;
  }

  /// Every compound sub-expression in evaluation order (children before
  /// parents), ending with this expression itself if it is compound.
  ///
  /// Variables and constants are skipped since they are not "steps".
  /// This is what powers the intermediate columns of a truth table.
  List<Expression> get compoundSubexpressions {
    final result = <Expression>[];
    _collectCompound(result);
    return result;
  }

  void _collectVariables(Set<String> into);
  void _collectCompound(List<Expression> into);

  /// Wraps [child] in parentheses when it binds more loosely than required.
  static String _wrap(Expression child, {required bool parenthesize}) =>
      parenthesize ? '($child)' : child.toString();

  /// Each expression's printed form, computed once. Expressions are
  /// immutable, and equality and hashing use the printed form, so caching
  /// it keeps comparisons cheap (the proof search makes a great many).
  static final _printed = Expando<String>('printed');

  /// The expression in standard logic symbols with minimal parentheses.
  @override
  String toString() => _printed[this] ??= _print();

  /// Builds the printed form; see [toString].
  String _print();

  // Two expressions are equal when they print identically. Printing is
  // canonical (fixed symbols, minimal parentheses), so this is a cheap and
  // reliable way to de-duplicate repeated sub-expressions in a truth table.
  @override
  bool operator ==(Object other) =>
      other is Expression && other.toString() == toString();

  @override
  int get hashCode => toString().hashCode;
}

/// An atomic proposition such as `p` or `q1`.
final class Variable extends Expression {
  const Variable(this.name);

  final String name;

  @override
  bool evaluate(Map<String, bool> assignment) {
    final value = assignment[name];
    if (value == null) {
      throw StateError('No truth value assigned to "$name".');
    }
    return value;
  }

  @override
  int get precedence => Precedence.atom;

  @override
  void _collectVariables(Set<String> into) => into.add(name);

  @override
  void _collectCompound(List<Expression> into) {}

  @override
  String _print() => name;
}

/// The constants True (`T`) and False (`F`).
final class Constant extends Expression {
  const Constant(this.value);

  final bool value;

  @override
  bool evaluate(Map<String, bool> assignment) => value;

  @override
  int get precedence => Precedence.atom;

  @override
  void _collectVariables(Set<String> into) {}

  @override
  void _collectCompound(List<Expression> into) {}

  @override
  String _print() => value ? 'T' : 'F';
}

/// Negation: `¬operand`.
final class Not extends Expression {
  const Not(this.operand);

  final Expression operand;

  @override
  bool evaluate(Map<String, bool> assignment) => !operand.evaluate(assignment);

  @override
  int get precedence => Precedence.not;

  @override
  void _collectVariables(Set<String> into) => operand._collectVariables(into);

  @override
  void _collectCompound(List<Expression> into) {
    operand._collectCompound(into);
    into.add(this);
  }

  @override
  String _print() =>
      '¬${Expression._wrap(operand, parenthesize: operand.precedence < Precedence.not)}';
}

/// A binary connective applied to two operands, e.g. `p ∧ q`.
final class Binary extends Expression {
  const Binary(this.operator, this.left, this.right);

  final BinaryOperator operator;
  final Expression left;
  final Expression right;

  @override
  bool evaluate(Map<String, bool> assignment) =>
      operator.apply(left.evaluate(assignment), right.evaluate(assignment));

  @override
  int get precedence => operator.precedence;

  @override
  void _collectVariables(Set<String> into) {
    left._collectVariables(into);
    right._collectVariables(into);
  }

  @override
  void _collectCompound(List<Expression> into) {
    left._collectCompound(into);
    right._collectCompound(into);
    into.add(this);
  }

  @override
  String _print() {
    final leftNeedsParens = _needsParens(
      left,
      groupingSide: !operator.rightAssociative,
    );
    final rightNeedsParens = _needsParens(
      right,
      groupingSide: operator.rightAssociative,
    );
    return '${Expression._wrap(left, parenthesize: leftNeedsParens)} '
        '${operator.symbol} '
        '${Expression._wrap(right, parenthesize: rightNeedsParens)}';
  }

  /// Whether [child] must be parenthesised when printed under this node.
  ///
  /// [groupingSide] is the side the operator associates toward (left for
  /// most, right for →). Looser children always need parentheses. A child at
  /// the same precedence may skip them only on the grouping side, and only
  /// when it is the same chainable operator: `p ∧ q ∧ r` and `p → q → r`
  /// are fine, but `(p → q) → r`, `p ∧ (q ∧ r)`, `(p ∧ q) ↑ r` and
  /// `(p ↑ q) ↑ r` keep theirs.
  bool _needsParens(Expression child, {required bool groupingSide}) {
    final p = operator.precedence;
    if (child.precedence != p) return child.precedence < p;
    return !(groupingSide &&
        operator.chainable &&
        child is Binary &&
        child.operator == operator);
  }
}
