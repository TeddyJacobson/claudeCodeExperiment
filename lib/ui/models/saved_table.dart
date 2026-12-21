/// A truth table the user saved: its name and what is needed to rebuild it.
///
/// Only the typed propositions are stored, not the computed table, which is
/// cheap to rebuild and always matches the current parser.
class SavedTable {
  const SavedTable({
    required this.id,
    required this.name,
    required this.propositions,
    required this.lastEdited,
    this.showSteps = true,
  });

  /// Stable identifier, so renaming a table still updates the same entry.
  final String id;
  final String name;

  /// The text of each proposition field, in order.
  final List<String> propositions;

  /// Whether the "Show steps" columns were on.
  final bool showSteps;

  /// When it was last saved.
  final DateTime lastEdited;

  /// A fresh identifier for a table that has never been saved.
  static String newId() => DateTime.now().microsecondsSinceEpoch.toString();

  Map<String, Object> toJson() => {
    'id': id,
    'name': name,
    'propositions': propositions,
    'showSteps': showSteps,
    'lastEdited': lastEdited.toIso8601String(),
  };

  /// Reads one entry written by [toJson]; throws [FormatException] (or a
  /// [TypeError]) if the data is not in that shape.
  factory SavedTable.fromJson(Map<String, dynamic> json) => SavedTable(
    id: json['id'] as String,
    name: json['name'] as String,
    propositions: [for (final p in json['propositions'] as List) p as String],
    showSteps: json['showSteps'] as bool? ?? true,
    lastEdited: DateTime.parse(json['lastEdited'] as String),
  );
}
