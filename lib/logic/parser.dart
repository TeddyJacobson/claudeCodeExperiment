/// Recursive-descent parser for propositional logic.
///
/// Grammar, from loosest to tightest binding (see [Precedence]):
///
/// ```text
/// iff      := implies ( '↔' implies )*        left-associative
/// implies  := xor ( '→' implies )?            right-associative
/// xor      := or ( '⊕' or )*                  left-associative
/// or       := and ( '∨' and )*                left-associative
/// and      := unary ( ('∧' | '↑') unary )*    left-associative
/// unary    := '¬' unary | primary
/// primary  := VARIABLE | 'T' | 'F' | '(' iff ')'
/// ```
library;

import 'expression.dart';
import 'lexer.dart';
import 'parse_exception.dart';

/// Longest proposition accepted, in characters.
///
/// Parsing, printing and evaluating are all recursive, so an absurdly long
/// input (e.g. thousands of pasted `(` or `p & p & ...`) could overflow the
/// stack and crash the app. No textbook proposition comes close to this.
const int maxPropositionLength = 250;

/// Parses a single proposition, e.g. `p -> (q & ~r)`.
///
/// Throws a [ParseException] describing the first problem found.
Expression parseProposition(String source) {
  if (source.length > maxPropositionLength) {
    throw const ParseException(
      'Proposition is too long (max $maxPropositionLength characters)',
      column: maxPropositionLength,
    );
  }
  return _Parser(tokenize(source)).parseAll();
}

class _Parser {
  _Parser(this._tokens);

  final List<Token> _tokens;
  int _position = 0;

  Token get _current => _tokens[_position];

  /// Consumes the current token if it has [type].
  bool _match(TokenType type) {
    if (_current.type != type) return false;
    _position++;
    return true;
  }

  Expression parseAll() {
    if (_current.type == TokenType.endOfInput) {
      throw const ParseException('Proposition is empty', column: 0);
    }
    final expression = _parseIff();
    if (_current.type != TokenType.endOfInput) {
      throw _unexpected();
    }
    return expression;
  }

  /// Shared loop for every left-associative binary level.
  ///
  /// [operators] maps each token accepted at this level to the connective it
  /// builds; a level may hold several (∧ and ↑ share one).
  Expression _parseLeftAssociative(
    Map<TokenType, BinaryOperator> operators,
    Expression Function() parseOperand,
  ) {
    var left = parseOperand();
    while (true) {
      final operator = operators[_current.type];
      if (operator == null) return left;
      _position++;
      left = Binary(operator, left, parseOperand());
    }
  }

  Expression _parseIff() => _parseLeftAssociative(
        const {TokenType.iff: BinaryOperator.iff},
        _parseImplies,
      );

  Expression _parseImplies() {
    final left = _parseXor();
    if (_match(TokenType.implies)) {
      // Recursing (instead of looping) gives right-associativity.
      return Binary(BinaryOperator.implies, left, _parseImplies());
    }
    return left;
  }

  Expression _parseXor() => _parseLeftAssociative(
        const {TokenType.xor: BinaryOperator.xor},
        _parseOr,
      );

  Expression _parseOr() => _parseLeftAssociative(
        const {TokenType.or: BinaryOperator.or},
        _parseAnd,
      );

  Expression _parseAnd() => _parseLeftAssociative(
        const {
          TokenType.and: BinaryOperator.and,
          TokenType.nand: BinaryOperator.nand,
        },
        _parseUnary,
      );

  Expression _parseUnary() {
    if (_match(TokenType.not)) return Not(_parseUnary());
    return _parsePrimary();
  }

  Expression _parsePrimary() {
    final token = _current;
    switch (token.type) {
      case TokenType.variable:
        _position++;
        return Variable(token.text);
      case TokenType.trueConstant:
        _position++;
        return const Constant(true);
      case TokenType.falseConstant:
        _position++;
        return const Constant(false);
      case TokenType.leftParen:
        _position++;
        final inner = _parseIff();
        if (!_match(TokenType.rightParen)) {
          throw ParseException(
            'Missing closing ")" for "(" at column ${token.offset + 1}',
            column: _current.offset,
          );
        }
        return inner;
      default:
        throw _unexpected();
    }
  }

  /// Builds an error for whatever token is sitting at the current position.
  ParseException _unexpected() {
    final token = _current;
    return switch (token.type) {
      TokenType.endOfInput => ParseException(
          'Proposition ends unexpectedly (missing an operand?)',
          column: token.offset,
        ),
      TokenType.rightParen => ParseException(
          'Unmatched ")"',
          column: token.offset,
        ),
      _ => ParseException(
          'Unexpected "${token.text}"',
          column: token.offset,
        ),
    };
  }
}
