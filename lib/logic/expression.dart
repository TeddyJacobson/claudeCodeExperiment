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

  /// Variables, constants and parenthesised groups never need extra parens.
  static const int atom = 7;
}

/// The binary connectives supported by the app.
enum BinaryOperator {
  and('∧', Precedence.and),
  or('∨', Precedence.or),
  xor('⊕', Precedence.xor),
  implies('→', Precedence.implies, rightAssociative: true),
  iff('↔', Precedence.iff);

  const BinaryOperator(
    this.symbol,
    this.precedence, {
    this.rightAssociative = false,
  });

  /// Unicode symbol used when displaying the operator.
  final String symbol;

  /// How tightly the operator binds (see [Precedence]).
  final int precedence;

  /// `p → q → r` groups as `p → (q → r)`; every other operator groups left.
  final bool rightAssociative;

  /// Applies the connective's truth function.
  bool apply(bool a, bool b) => switch (this) {
        BinaryOperator.and => a && b,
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

  /// Whether this node is an atomic proposition (a single variable).
  bool get isAtomic => this is Variable;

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
  String toString() => name;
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
  String toString() => value ? 'T' : 'F';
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
  void _collectVariables(Set<String> into) =>
      operand._collectVariables(into);

  @override
  void _collectCompound(List<Expression> into) {
    operand._collectCompound(into);
    into.add(this);
  }

  @override
  String toString() => '¬${Expression._wrap(
        operand,
        parenthesize: operand.precedence < Precedence.not,
      )}';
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
  String toString() {
    final p = operator.precedence;
    // On the side the operator does NOT associate toward, a child with the
    // same precedence still needs parentheses: (p → q) → r, p ∧ (q ∧ r).
    final leftNeedsParens = operator.rightAssociative
        ? left.precedence <= p
        : left.precedence < p;
    final rightNeedsParens = operator.rightAssociative
        ? right.precedence < p
        : right.precedence <= p;
    return '${Expression._wrap(left, parenthesize: leftNeedsParens)} '
        '${operator.symbol} '
        '${Expression._wrap(right, parenthesize: rightNeedsParens)}';
  }
}
