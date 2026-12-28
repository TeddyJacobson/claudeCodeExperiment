import 'saved_item.dart';

/// An argument the user saved in the Valid Argument Solver: its premises
/// and the conclusion to reach from them.
class SavedArgument extends SavedItem {
  const SavedArgument({
    required super.id,
    required super.name,
    required super.lastEdited,
    this.premises = const [],
    this.conclusion = '',
  });

  /// The text of each premise field, in order.
  final List<String> premises;

  /// The text of the conclusion field.
  final String conclusion;

  @override
  Map<String, Object> toJson() => {
    ...baseJson,
    'premises': premises,
    'conclusion': conclusion,
  };

  /// Reads one entry written by [toJson]; throws [FormatException] (or a
  /// [TypeError]) if the data is not in that shape. Entries saved before
  /// premises existed load with none.
  factory SavedArgument.fromJson(Map<String, dynamic> json) => SavedArgument(
    id: json['id'] as String,
    name: json['name'] as String,
    lastEdited: DateTime.parse(json['lastEdited'] as String),
    premises: [for (final p in json['premises'] as List? ?? []) p as String],
    conclusion: json['conclusion'] as String? ?? '',
  );
}
