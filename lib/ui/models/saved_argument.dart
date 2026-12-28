import 'saved_item.dart';

/// An argument the user saved in the Valid Argument Solver.
///
/// For now only the shared fields are stored; the premises and conclusion
/// will be added with the solver itself.
class SavedArgument extends SavedItem {
  const SavedArgument({
    required super.id,
    required super.name,
    required super.lastEdited,
  });

  @override
  Map<String, Object> toJson() => baseJson;

  /// Reads one entry written by [toJson]; throws [FormatException] (or a
  /// [TypeError]) if the data is not in that shape.
  factory SavedArgument.fromJson(Map<String, dynamic> json) => SavedArgument(
    id: json['id'] as String,
    name: json['name'] as String,
    lastEdited: DateTime.parse(json['lastEdited'] as String),
  );
}
