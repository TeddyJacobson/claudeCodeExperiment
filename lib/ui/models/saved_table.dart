import 'saved_item.dart';

/// A truth table the user saved: its name and what is needed to rebuild it.
///
/// Only the typed propositions are stored, not the computed table, which is
/// cheap to rebuild and always matches the current parser.
class SavedTable extends SavedItem {
  const SavedTable({
    required super.id,
    required super.name,
    required this.propositions,
    required super.lastEdited,
    this.showSteps = true,
  });

  /// The text of each proposition field, in order.
  final List<String> propositions;

  /// Whether the "Show steps" columns were on.
  final bool showSteps;

  @override
  Map<String, Object> toJson() => {
    ...baseJson,
    'propositions': propositions,
    'showSteps': showSteps,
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
