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

/// A set of connectives, one bit each, for checking quickly whether a formula
/// has any that matter.
extension type const Connectives._(int _bits) {
  static const none = Connectives._(0);
  static const not = Connectives._(1);
  static const and = Connectives._(2);
  static const nand = Connectives._(4);
  static const or = Connectives._(8);
  static const xor = Connectives._(16);
  static const implies = Connectives._(32);
  static const iff = Connectives._(64);

  // The combinations that rules look for.
  static const andOr = Connectives._(2 + 8);
  static const notAndOr = Connectives._(1 + 2 + 8);
  static const andOrIff = Connectives._(2 + 8 + 64);
  static const orImplies = Connectives._(8 + 32);
  static const notNand = Connectives._(1 + 4);
  static const notAndXor = Connectives._(1 + 2 + 16);

  static Connectives of(BinaryOperator operator) => switch (operator) {
    BinaryOperator.and => and,
    BinaryOperator.nand => nand,
    BinaryOperator.or => or,
    BinaryOperator.xor => xor,
    BinaryOperator.implies => implies,
    BinaryOperator.iff => iff,
  };

  Connectives operator |(Connectives other) =>
      Connectives._(_bits | other._bits);

  /// Whether the two sets have any connective in common.
  bool overlaps(Connectives other) => _bits & other._bits != 0;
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

  /// This expression and everything it is made of, down to the variables.
  Set<Expression> get parts => {
    this,
    ...switch (this) {
      Variable() || Constant() => const <Expression>{},
      Not(:final operand) => operand.parts,
      Binary(:final left, :final right) => {...left.parts, ...right.parts},
    },
  };

  void _collectVariables(Set<String> into);
  void _collectCompound(List<Expression> into);

  /// Wraps [child] in parentheses when it binds more loosely than required.
  static String _wrap(Expression child, {required bool parenthesize}) =>
      parenthesize ? '($child)' : child.toString();

  /// The expression in standard logic symbols with minimal parentheses. Two
  /// expressions print identically exactly when they are equal.
  @override
  String toString();

  /// How many variables, constants, and connectives this is made of.
  int get size;

  /// The connective that joins this expression's outermost parts, if any.
  Connectives get top => switch (this) {
    Variable() || Constant() => Connectives.none,
    Not() => Connectives.not,
    Binary(:final operator) => Connectives.of(operator),
  };

  /// Every connective used anywhere in this expression.
  Connectives get connectives;

  // Expressions are equal when they have the same structure. The proof search
  // compares and holds a great many, so compound ones work out their hash,
  // size, and connectives once, from their parts. (Keeping their text instead
  // used gigabytes.)
  @override
  bool operator ==(Object other);

  @override
  int get hashCode;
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

  @override
  int get size => 1;

  @override
  Connectives get connectives => Connectives.none;

  @override
  bool operator ==(Object other) => other is Variable && other.name == name;

  @override
  int get hashCode => name.hashCode;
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

  @override
  int get size => 1;

  @override
  Connectives get connectives => Connectives.none;

  @override
  bool operator ==(Object other) => other is Constant && other.value == value;

  @override
  int get hashCode => value.hashCode;
}

/// Negation: `¬operand`.
final class Not extends Expression {
  Not(this.operand)
    : size = operand.size + 1,
      connectives = operand.connectives | Connectives.not,
      hashCode = Object.hash(Not, operand.hashCode);

  final Expression operand;

  @override
  final int size;

  @override
  final Connectives connectives;

  @override
  final int hashCode;

  @override
  bool operator ==(Object other) =>
      identical(other, this) ||
      other is Not && other.hashCode == hashCode && other.operand == operand;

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
  String toString() =>
      '¬${Expression._wrap(operand, parenthesize: operand.precedence < Precedence.not)}';
}

/// A binary connective applied to two operands, e.g. `p ∧ q`.
final class Binary extends Expression {
  Binary(this.operator, this.left, this.right)
    : size = left.size + right.size + 1,
      connectives =
          left.connectives | right.connectives | Connectives.of(operator),
      hashCode = Object.hash(operator, left.hashCode, right.hashCode);

  final BinaryOperator operator;
  final Expression left;
  final Expression right;

  @override
  final int size;

  @override
  final Connectives connectives;

  @override
  final int hashCode;

  @override
  bool operator ==(Object other) =>
      identical(other, this) ||
      other is Binary &&
          other.hashCode == hashCode &&
          other.operator == operator &&
          other.left == left &&
          other.right == right;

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
