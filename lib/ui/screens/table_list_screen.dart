import 'package:flutter/material.dart';

import '../models/notifier_scope.dart';
import '../models/saved_table.dart';
import '../models/table_library.dart';
import '../utils/last_edited.dart';
import 'truth_table_screen.dart';

/// The Truth Table tab: a "Create new" button above every saved table,
/// most recently edited first. Tapping one opens it in the editor.
class TableListScreen extends StatelessWidget {
  const TableListScreen({super.key});

  /// Opens [table] in the editor, or a blank new table if it is null.
  ///
  /// The editor goes on the root navigator, so it fills the screen (no
  /// bottom bar) and its back arrow returns here.
  static void openEditor(BuildContext context, [SavedTable? table]) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => TruthTableScreen(table: table)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final library = TableLibrary.of(context);
    final tables = library.tables;

    return Scaffold(
      appBar: AppBar(title: const Text('Truth Table Generator')),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        // Index 0 is the button (and the empty-list hint); tables follow.
        itemCount: tables.length + 1,
        itemBuilder: (context, i) {
          if (i == 0) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                  ),
                  onPressed: () => openEditor(context),
                  icon: const Icon(Icons.add),
                  label: const Text('Create new'),
                ),
                const SizedBox(height: 16),
                if (tables.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Saved truth tables will appear here.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ),
              ],
            );
          }
          return _SavedTableTile(table: tables[i - 1]);
        },
      ),
    );
  }
}

/// One saved table: its name and when it was last edited. Swipe it away to
/// delete it (with Undo).
class _SavedTableTile extends StatelessWidget {
  const _SavedTableTile({required this.table});

  final SavedTable table;

  void _delete(BuildContext context) {
    // read, not of: an event handler must not subscribe to changes.
    final library = NotifierScope.read<TableLibrary>(context);
    final messenger = ScaffoldMessenger.of(context);
    library.delete(table.id);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Deleted "${table.name}"'),
          // Saving the same table again puts it back unchanged.
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => library.save(table),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Dismissible(
        key: ValueKey(table.id),
        direction: DismissDirection.endToStart,
        onDismissed: (_) => _delete(context),
        background: Container(
          alignment: AlignmentDirectional.centerEnd,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          decoration: BoxDecoration(
            color: colors.errorContainer,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(Icons.delete_outline, color: colors.onErrorContainer),
        ),
        child: Card(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 4,
            ),
            title: Text(
              table.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: Text(
              'Last edited ${formatLastEdited(table.lastEdited)}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            onTap: () => TableListScreen.openEditor(context, table),
          ),
        ),
      ),
    );
  }
}
