/// Turns raw proposition text into a list of [Token]s for the parser.
///
/// The lexer is deliberately forgiving about notation so users can type with
/// a normal keyboard. Each connective accepts several spellings:
///
/// | Meaning     | Accepted input                          |
/// |-------------|-----------------------------------------|
/// | not         | `¬`  `~`  `!`  `not`                    |
/// | and         | `∧`  `&`  `&&`  `^`  `/\`  `and`        |
/// | nand        | `↑`  `|`  `nand`  (Sheffer stroke)      |
/// | or          | `∨`  `||`  `\/`  `or`                   |
/// | xor         | `⊕`  `xor`                              |
/// | implies     | `→`  `->`  `=>`  `⇒`  `implies`         |
/// | iff         | `↔`  `<->`  `<=>`  `⇔`  `iff`           |
/// | true/false  | `T` `F` `⊤` `⊥` `1` `0` `true` `false`  |
///
/// Word forms are case-insensitive. Any other identifier (letters, digits, and
/// `_`, starting with a letter) is an atomic proposition, e.g. `p`, `q2`.
library;

import 'parse_exception.dart';

/// Kinds of token the parser understands.
enum TokenType {
  variable,
  trueConstant,
  falseConstant,
  not,
  and,
  nand,
  or,
  xor,
  implies,
  iff,
  leftParen,
  rightParen,
  endOfInput,
}

/// A single lexical unit together with where it appeared in the input.
class Token {
  const Token(this.type, this.text, this.offset);

  final TokenType type;

  /// The exact source text, e.g. `->` or `p`.
  final String text;

  /// Character offset of the token's first character within the line.
  final int offset;
}

/// Every symbol the lexer knows. Multi-character symbols come first so the
/// longest match wins: `||` is or, not two Sheffer strokes; `&&` is one and.
const List<(String, TokenType)> _symbols = [
  ('<->', TokenType.iff),
  ('<=>', TokenType.iff),
  ('->', TokenType.implies),
  ('=>', TokenType.implies),
  ('&&', TokenType.and),
  ('||', TokenType.or),
  (r'/\', TokenType.and),
  (r'\/', TokenType.or),
  ('¬', TokenType.not),
  ('~', TokenType.not),
  ('!', TokenType.not),
  ('∧', TokenType.and),
  ('&', TokenType.and),
  ('^', TokenType.and),
  ('↑', TokenType.nand),
  ('∨', TokenType.or),
  ('|', TokenType.nand),
  ('⊕', TokenType.xor),
  ('→', TokenType.implies),
  ('⇒', TokenType.implies),
  ('↔', TokenType.iff),
  ('⇔', TokenType.iff),
  ('⊤', TokenType.trueConstant),
  ('⊥', TokenType.falseConstant),
  ('1', TokenType.trueConstant),
  ('0', TokenType.falseConstant),
  ('(', TokenType.leftParen),
  (')', TokenType.rightParen),
];

/// Reserved words (compared case-insensitively, except `T`/`F` below).
const Map<String, TokenType> _keywords = {
  'not': TokenType.not,
  'and': TokenType.and,
  'nand': TokenType.nand,
  'or': TokenType.or,
  'xor': TokenType.xor,
  'implies': TokenType.implies,
  'iff': TokenType.iff,
  'true': TokenType.trueConstant,
  'false': TokenType.falseConstant,
};

final RegExp _identifierStart = RegExp(r'[A-Za-z]');
final RegExp _identifierPart = RegExp(r'[A-Za-z0-9_]');

/// Splits a single line of [source] into tokens, ending with
/// [TokenType.endOfInput].
///
/// Throws a [ParseException] on any character that is not part of the
/// notation above, unless [lenient] is true, in which case such characters
/// are skipped. Lenient mode is for things like syntax highlighting, which
/// must cope with half-typed input.
List<Token> tokenize(String source, {bool lenient = false}) {
  final tokens = <Token>[];
  var i = 0;

  outer:
  while (i < source.length) {
    final char = source[i];

    if (char.trim().isEmpty) {
      i++;
      continue;
    }

    // Identifiers and word operators.
    if (_identifierStart.hasMatch(char)) {
      final start = i;
      while (i < source.length && _identifierPart.hasMatch(source[i])) {
        i++;
      }
      final word = source.substring(start, i);
      tokens.add(Token(_classifyWord(word), word, start));
      continue;
    }

    // Symbolic operators and punctuation.
    for (final (symbol, type) in _symbols) {
      if (source.startsWith(symbol, i)) {
        tokens.add(Token(type, symbol, i));
        i += symbol.length;
        continue outer;
      }
    }

    if (!lenient) {
      throw ParseException('Unexpected character "$char"', column: i);
    }
    i++;
  }

  tokens.add(Token(TokenType.endOfInput, '', source.length));
  return tokens;
}

/// Where the True/False constants (`T`, `F`, `1`, `0`, `true`, ...) appear in
/// [source], so the UI can colour them differently from variables.
///
/// Each record is the constant's start and end offset (end exclusive) and its
/// value. Works on incomplete or invalid input.
Iterable<({int start, int end, bool value})> findConstants(String source) =>
    tokenize(source, lenient: true)
        .where(
          (t) =>
              t.type == TokenType.trueConstant ||
              t.type == TokenType.falseConstant,
        )
        .map(
          (t) => (
            start: t.offset,
            end: t.offset + t.text.length,
            value: t.type == TokenType.trueConstant,
          ),
        );

/// Decides whether [word] is a keyword, a constant, or a variable name.
TokenType _classifyWord(String word) {
  // A lone capital T or F is a constant; lowercase t/f stay usable as
  // variable names.
  if (word == 'T') return TokenType.trueConstant;
  if (word == 'F') return TokenType.falseConstant;
  return _keywords[word.toLowerCase()] ?? TokenType.variable;
}
