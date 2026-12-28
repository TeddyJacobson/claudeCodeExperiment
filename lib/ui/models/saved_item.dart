/// Something the user saved from an editor (a truth table, an argument):
/// what every saved list shows and sorts by.
abstract class SavedItem {
  const SavedItem({
    required this.id,
    required this.name,
    required this.lastEdited,
  });

  /// Stable identifier, so renaming an item still updates the same entry.
  final String id;
  final String name;

  /// When it was last saved.
  final DateTime lastEdited;

  /// A fresh identifier for an item that has never been saved.
  static String newId() => DateTime.now().microsecondsSinceEpoch.toString();

  /// The stored form; subclasses add their own fields to [baseJson].
  Map<String, Object> toJson();

  /// The fields every item stores.
  Map<String, Object> get baseJson => {
    'id': id,
    'name': name,
    'lastEdited': lastEdited.toIso8601String(),
  };
}
