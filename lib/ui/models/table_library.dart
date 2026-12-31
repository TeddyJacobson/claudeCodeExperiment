import 'saved_library.dart';
import 'saved_table.dart';

/// Every saved truth table, kept on the device.
class TableLibrary extends SavedLibrary<SavedTable> {
  /// An in-memory library that is not saved (the default for tests).
  TableLibrary([Iterable<SavedTable> tables = const []])
    : super('saved_tables', SavedTable.fromJson, tables);

  /// The saved tables; every later change is saved too.
  static Future<TableLibrary> load() async {
    final library = TableLibrary();
    await library.restore();
    return library;
  }
}
