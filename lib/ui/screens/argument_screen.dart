import 'package:flutter/material.dart';

import '../models/argument_library.dart';
import '../models/notifier_scope.dart';
import '../models/saved_argument.dart';
import '../models/saved_item.dart';
import '../widgets/editor_scaffold.dart';

/// The Valid Argument Solver editor. The name, Save button and
/// unsaved-changes check work like the truth table editor's.
///
/// Stub: the solver itself is not built yet, so only the name is saved.
class ArgumentScreen extends StatefulWidget {
  /// Opens [argument] for editing, or a blank new one if it is null.
  const ArgumentScreen({super.key, this.argument});

  final SavedArgument? argument;

  @override
  State<ArgumentScreen> createState() => _ArgumentScreenState();
}

class _ArgumentScreenState extends State<ArgumentScreen> {
  /// Same id as the opened argument, or a new one; saving again updates it.
  late final String _id = widget.argument?.id ?? SavedItem.newId();

  void _save(String name) {
    NotifierScope.read<ArgumentLibrary>(context)
        .save(SavedArgument(id: _id, name: name, lastEdited: DateTime.now()));
  }

  @override
  Widget build(BuildContext context) {
    return EditorScaffold(
      initialName: widget.argument?.name,
      // Nothing to edit besides the name yet.
      hasUnsavedContent: () => false,
      onSave: _save,
      body: Center(
        child: Text('Stub', style: Theme.of(context).textTheme.headlineMedium),
      ),
    );
  }
}
