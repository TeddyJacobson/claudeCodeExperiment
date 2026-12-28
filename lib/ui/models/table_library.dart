import 'package:flutter/widgets.dart';

import 'notifier_scope.dart';
import 'saved_library.dart';
import 'saved_table.dart';

/// Every saved truth table, kept on the device.
///
/// Widgets read it with [TableLibrary.of] and rebuild when it changes.
class TableLibrary extends SavedLibrary<SavedTable> {
  /// An in-memory library that is not saved (the default for tests).
  TableLibrary([Iterable<SavedTable> tables = const []])
    : super('saved_tables', SavedTable.fromJson, tables);

  /// The app's library (provided by a [NotifierScope] at the root).
  static TableLibrary of(BuildContext context) =>
      NotifierScope.of<TableLibrary>(context);

  /// The saved tables; every later change is saved too.
  static Future<TableLibrary> load() async {
    final library = TableLibrary();
    await library.restore();
    return library;
  }
}
