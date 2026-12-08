/// Error raised when proposition text cannot be tokenized or parsed.
class ParseException implements Exception {
  const ParseException(this.message, {required this.column});

  /// Human readable description of the problem.
  final String message;

  /// Zero-based character offset where the problem was found.
  final int column;

  /// Message suitable for showing to the user (1-based column).
  @override
  String toString() => 'Column ${column + 1}: $message';
}
