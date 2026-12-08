/// Recursive-descent parser for propositional logic.
///
/// Grammar, from loosest to tightest binding (see [Precedence]):
///
/// ```text
/// iff      := implies ( '↔' implies )*        left-associative
/// implies  := xor ( '→' implies )?            right-associative
/// xor      := or ( '⊕' or )*                  left-associative
/// or       := and ( '∨' and )*                left-associative
/// and      := unary ( '∧' unary )*            left-associative
/// unary    := '¬' unary | primary
/// primary  := VARIABLE | 'T' | 'F' | '(' iff ')'
/// ```
library;

import 'expression.dart';
import 'lexer.dart';
import 'parse_exception.dart';

/// Parses a single proposition, e.g. `p -> (q & ~r)`.
///
/// Throws a [ParseException] describing the first problem found.
Expression parseProposition(String source) =>
    _Parser(tokenize(source)).parseAll();

/// Parses every non-blank line of [source] as its own proposition.
///
/// Errors are reported with the line they occurred on.
List<Expression> parsePropositions(String source) {
  final lines = source.split('\n');
  final result = <Expression>[];
  for (var i = 0; i < lines.length; i++) {
    if (lines[i].trim().isEmpty) continue;
    try {
      result.add(parseProposition(lines[i]));
    } on ParseException catch (e) {
      throw e.onLine(i);
    }
  }
  return result;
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
  Expression _parseLeftAssociative(
    TokenType token,
    BinaryOperator operator,
    Expression Function() parseOperand,
  ) {
    var left = parseOperand();
    while (_match(token)) {
      left = Binary(operator, left, parseOperand());
    }
    return left;
  }

  Expression _parseIff() =>
      _parseLeftAssociative(TokenType.iff, BinaryOperator.iff, _parseImplies);

  Expression _parseImplies() {
    final left = _parseXor();
    if (_match(TokenType.implies)) {
      // Recursing (instead of looping) gives right-associativity.
      return Binary(BinaryOperator.implies, left, _parseImplies());
    }
    return left;
  }

  Expression _parseXor() =>
      _parseLeftAssociative(TokenType.xor, BinaryOperator.xor, _parseOr);

  Expression _parseOr() =>
      _parseLeftAssociative(TokenType.or, BinaryOperator.or, _parseAnd);

  Expression _parseAnd() =>
      _parseLeftAssociative(TokenType.and, BinaryOperator.and, _parseUnary);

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
