import 'package:discrete_math_solver/ui/models/saved_table.dart';
import 'package:discrete_math_solver/ui/models/table_library.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

SavedTable table(String id, {String name = 'T', int day = 1}) => SavedTable(
  id: id,
  name: name,
  propositions: const ['p -> q', 'q'],
  showSteps: false,
  lastEdited: DateTime(2026, 12, day),
);

void main() {
  test('JSON round-trip keeps every field', () {
    final original = table('a', name: 'Modus ponens');
    final copy = SavedTable.fromJson(original.toJson());
    expect(copy.id, 'a');
    expect(copy.name, 'Modus ponens');
    expect(copy.propositions, ['p -> q', 'q']);
    expect(copy.showSteps, isFalse);
    expect(copy.lastEdited, original.lastEdited);
  });

  test('saved tables come back on the next load', () async {
    SharedPreferences.setMockInitialValues({});
    final library = await TableLibrary.load();
    library
      ..save(table('a'))
      ..save(table('b'));
    final reloaded = await TableLibrary.load();
    expect(reloaded.tables.map((t) => t.id), unorderedEquals(['a', 'b']));
  });

  test('saving the same id replaces it; delete removes it', () async {
    SharedPreferences.setMockInitialValues({});
    final library = await TableLibrary.load()
      ..save(table('a', name: 'Old'));
    library.save(table('a', name: 'New'));
    expect(library.tables.single.name, 'New');
    library.delete('a');
    expect((await TableLibrary.load()).tables, isEmpty);
  });

  test('deleteAll empties the saved library', () async {
    SharedPreferences.setMockInitialValues({});
    final library = await TableLibrary.load()
      ..save(table('a'))
      ..save(table('b'))
      ..deleteAll();
    expect(library.tables, isEmpty);
    expect((await TableLibrary.load()).tables, isEmpty);
  });

  test('most recently edited first', () {
    final library = TableLibrary([
      table('old', day: 1),
      table('new', day: 9),
      table('mid', day: 5),
    ]);
    expect(library.tables.map((t) => t.id), ['new', 'mid', 'old']);
  });

  test('unreadable data is skipped, never fatal', () async {
    SharedPreferences.setMockInitialValues({
      'saved_tables':
          '[{"id":"ok","name":"Fine","propositions":["p"],'
          '"lastEdited":"2026-12-01T00:00:00.000"}, {"id": 5}, "junk"]',
    });
    expect((await TableLibrary.load()).tables.single.id, 'ok');

    SharedPreferences.setMockInitialValues({'saved_tables': 'not json'});
    expect((await TableLibrary.load()).tables, isEmpty);

    SharedPreferences.setMockInitialValues({'saved_tables': '{"a": 1}'});
    expect((await TableLibrary.load()).tables, isEmpty);
  });
}
