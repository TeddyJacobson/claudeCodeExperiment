/// Error raised when proposition text cannot be tokenized or parsed.
class ParseException implements Exception {
  const ParseException(this.message, {required this.column, this.line});

  /// Human readable description of the problem.
  final String message;

  /// Zero-based character offset within the offending line.
  final int column;

  /// Zero-based line number, when the input had several lines.
  final int? line;

  /// Returns a copy that also records which line the error was on.
  ParseException onLine(int line) =>
      ParseException(message, column: column, line: line);

  /// Message suitable for showing to the user (1-based positions).
  @override
  String toString() {
    final where = line == null
        ? 'Column ${column + 1}'
        : 'Line ${line! + 1}, column ${column + 1}';
    return '$where: $message';
  }
}
