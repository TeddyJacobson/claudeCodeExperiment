import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'device_storage.dart';
import 'saved_item.dart';

/// Every saved item of one kind (e.g. truth tables), kept on the device
/// under [storageKey] as a JSON list of [SavedItem.toJson] maps.
///
/// Each kind subclasses this, so each gets its own type to provide with a
/// [NotifierScope] and its own storage key.
abstract class SavedLibrary<T extends SavedItem> extends ChangeNotifier {
  /// An in-memory library; it is saved only after [restore].
  SavedLibrary(this.storageKey, this._fromJson, Iterable<T> items)
    : _items = {for (final item in items) item.id: item};

  final String storageKey;

  /// Reads one stored entry; throws if the entry is not in the right shape.
  final T Function(Map<String, dynamic>) _fromJson;

  final Map<String, T> _items;

  /// Where changes are saved; null means they are kept in memory only.
  SharedPreferences? _prefs;

  /// Loads the saved items, and saves every later change (or stays empty
  /// and unsaved if device storage can't be opened).
  ///
  /// Entries that can't be read are skipped rather than failing the whole
  /// library.
  Future<void> restore() async {
    final prefs = await openDeviceStorage();
    if (prefs == null) return;
    try {
      final stored = jsonDecode(prefs.getString(storageKey) ?? '[]') as List;
      for (final entry in stored) {
        try {
          final item = _fromJson(entry as Map<String, dynamic>);
          _items[item.id] = item;
        } catch (_) {
          // Skip this unreadable entry, keep the rest.
        }
      }
    } on FormatException {
      // Not valid JSON at all: start empty.
    } on TypeError {
      // Valid JSON but not a list: start empty.
    }
    _prefs = prefs;
  }

  /// All items, most recently edited first.
  List<T> get items =>
      _items.values.toList()
        ..sort((a, b) => b.lastEdited.compareTo(a.lastEdited));

  /// Adds [item], or replaces the saved one with the same id.
  void save(T item) => saveAll([item]);

  /// [save]s every one of [items] at once.
  void saveAll(Iterable<T> items) {
    for (final item in items) {
      _items[item.id] = item;
    }
    _changed();
  }

  /// Removes the item with [id] (if any).
  void delete(String id) {
    if (_items.remove(id) != null) _changed();
  }

  /// Removes every saved item.
  void deleteAll() {
    if (_items.isEmpty) return;
    _items.clear();
    _changed();
  }

  void _changed() {
    notifyListeners();
    _prefs?.setString(
      storageKey,
      jsonEncode([for (final item in _items.values) item.toJson()]),
    );
  }
}
