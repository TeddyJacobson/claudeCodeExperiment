import 'package:flutter/material.dart';

import '../models/notifier_scope.dart';
import '../models/saved_library.dart';
import 'confirm_removal.dart';

/// Deletes every item in library [L] after a warning. Destructive, so it is
/// red and always asks first; disabled when there is nothing to delete.
class DeleteAllTile<L extends SavedLibrary> extends StatelessWidget {
  const DeleteAllTile({super.key, required this.noun});

  /// What the library holds, singular ("truth table").
  final String noun;

  /// "1 truth table" style wording: [noun], made plural unless [count] is 1.
  String _nouns(int count) => count == 1 ? noun : '${noun}s';

  /// Asks for confirmation, then deletes everything.
  Future<void> _confirm(BuildContext context, L library) async {
    final count = library.items.length;
    final confirmed = await confirmRemoval(
      context,
      title: 'Delete all ${_nouns(2)}?',
      message:
          '${count == 1 ? 'Your' : 'All $count'} saved ${_nouns(count)} will '
          'be permanently deleted from this device. You will lose all of this '
          "data, and it can't be undone.",
      action: 'Delete all',
    );
    if (!confirmed || !context.mounted) return;
    library.deleteAll();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('Deleted all ${_nouns(2)}')));
  }

  @override
  Widget build(BuildContext context) {
    final library = NotifierScope.of<L>(context);
    final count = library.items.length;
    // Red while there is something to delete; null lets the disabled row
    // grey out normally.
    final error = count > 0 ? Theme.of(context).colorScheme.error : null;
    return ListTile(
      enabled: count > 0,
      leading: Icon(Icons.delete_forever_outlined, color: error),
      title: Text('Delete all ${_nouns(2)}', style: TextStyle(color: error)),
      subtitle: Text(
        count == 0 ? 'No saved ${_nouns(2)}' : '$count saved ${_nouns(count)}',
      ),
      onTap: () => _confirm(context, library),
    );
  }
}
