import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'notifier_scope.dart';
import 'saved_table.dart';

/// Every saved truth table, kept on the device.
///
/// Widgets read it with [TableLibrary.of] and rebuild when it changes.
class TableLibrary extends ChangeNotifier {
  /// An in-memory library that is not saved (the default for tests).
  TableLibrary([Iterable<SavedTable> tables = const []])
    : _tables = {for (final t in tables) t.id: t};

  /// The app's library (provided by a [NotifierScope] at the root).
  static TableLibrary of(BuildContext context) =>
      NotifierScope.of<TableLibrary>(context);

  /// Storage key; the value is a JSON list of [SavedTable.toJson] maps.
  static const _key = 'saved_tables';

  /// Where changes are saved; null means they are kept in memory only.
  SharedPreferences? _prefs;

  final Map<String, SavedTable> _tables;

  /// Reads the saved tables, and saves every later change.
  ///
  /// Entries that can't be read are skipped rather than failing the whole
  /// library, and if storage can't be opened the library starts empty
  /// (unsaved): a storage problem must never stop the app from starting.
  static Future<TableLibrary> load() async {
    final SharedPreferences prefs;
    try {
      prefs = await SharedPreferences.getInstance();
    } catch (_) {
      return TableLibrary();
    }
    final tables = <SavedTable>[];
    try {
      for (final entry in jsonDecode(prefs.getString(_key) ?? '[]') as List) {
        try {
          tables.add(SavedTable.fromJson(entry as Map<String, dynamic>));
        } catch (_) {
          // Skip this unreadable entry, keep the rest.
        }
      }
    } on FormatException {
      // Not valid JSON at all: start empty.
    } on TypeError {
      // Valid JSON but not a list: start empty.
    }
    return TableLibrary(tables).._prefs = prefs;
  }

  /// All tables, most recently edited first.
  List<SavedTable> get tables =>
      _tables.values.toList()
        ..sort((a, b) => b.lastEdited.compareTo(a.lastEdited));

  /// The table with [id], or null.
  SavedTable? operator [](String id) => _tables[id];

  /// Adds [table], or replaces the saved one with the same id.
  void save(SavedTable table) {
    _tables[table.id] = table;
    _changed();
  }

  /// Removes the table with [id] (if any).
  void delete(String id) {
    if (_tables.remove(id) != null) _changed();
  }

  /// Removes every saved table.
  void deleteAll() {
    if (_tables.isEmpty) return;
    _tables.clear();
    _changed();
  }

  void _changed() {
    notifyListeners();
    _prefs?.setString(
      _key,
      jsonEncode([for (final t in _tables.values) t.toJson()]),
    );
  }
}
