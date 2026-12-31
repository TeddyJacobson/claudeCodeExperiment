import 'package:flutter/material.dart';

import '../models/notifier_scope.dart';
import '../models/saved_item.dart';
import '../models/saved_library.dart';
import '../utils/last_edited.dart';
import '../utils/shorten_name.dart';
import '../widgets/scrollbar_view.dart';

/// A tab listing every item in library [L] under a "Create new" button,
/// most recently edited first. Tapping one opens it in its editor.
///
/// Shared by every feature that saves things (truth tables, arguments).
class SavedListScreen<T extends SavedItem, L extends SavedLibrary<T>>
    extends StatelessWidget {
  const SavedListScreen({
    super.key,
    required this.title,
    required this.editorBuilder,
  });

  /// Shown in the app bar.
  final String title;

  /// The editor for an item, or for a blank new one when given null.
  final Widget Function(T? item) editorBuilder;

  /// Opens [item] in the editor, or a blank new one if it is null.
  ///
  /// The editor goes on the root navigator, so it fills the screen (no
  /// bottom bar) and its back arrow returns here.
  void _openEditor(BuildContext context, [T? item]) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => editorBuilder(item)));
  }

  @override
  Widget build(BuildContext context) {
    final items = NotifierScope.of<L>(context).items;

    return Scaffold(
      appBar: AppBar(
        // Shrinks rather than cutting the title off.
        title: FittedBox(fit: BoxFit.scaleDown, child: Text(title)),
      ),
      // Scrollbar stays visible once the list is longer than the screen.
      body: ScrollbarView.builder(
        padding: const EdgeInsets.all(16),
        // Index 0 is the button; the saved items follow.
        itemCount: items.length + 1,
        itemBuilder: (context, i) {
          if (i == 0) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                onPressed: () => _openEditor(context),
                icon: const Icon(Icons.add),
                label: const Text('Create new'),
              ),
            );
          }
          final item = items[i - 1];
          return _SavedItemTile(
            item: item,
            onOpen: () => _openEditor(context, item),
            onDelete: () => _delete(context, item),
          );
        },
      ),
    );
  }

  /// Deletes [item], with an Undo that puts it back unchanged.
  void _delete(BuildContext context, T item) {
    // read, not of: an event handler must not subscribe to changes.
    final library = NotifierScope.read<L>(context);
    library.delete(item.id);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Deleted "${item.name}"'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => library.save(item),
          ),
        ),
      );
  }
}

/// One saved item: its name and when it was last edited. Swipe it away to
/// delete it.
class _SavedItemTile extends StatelessWidget {
  const _SavedItemTile({
    required this.item,
    required this.onOpen,
    required this.onDelete,
  });

  final SavedItem item;
  final VoidCallback onOpen;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final lastEdited = Text(
      'Last edited ${formatLastEdited(item.lastEdited)}',
      style: Theme.of(context).textTheme.bodySmall,
    );
    // On a narrow phone or with a large font size, the date goes under the
    // name instead of squeezing it.
    final narrow =
        MediaQuery.widthOf(context) /
            MediaQuery.textScalerOf(context).scale(1) <
        300;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Dismissible(
        key: ValueKey(item.id),
        direction: DismissDirection.endToStart,
        onDismissed: (_) => onDelete(),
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
            // Long names wrap (the row grows) up to a length cap.
            title: Text(shortenName(item.name)),
            subtitle: narrow ? lastEdited : null,
            trailing: narrow ? null : lastEdited,
            onTap: onOpen,
          ),
        ),
      ),
    );
  }
}
