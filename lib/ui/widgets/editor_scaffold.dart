import 'package:flutter/material.dart';

/// The frame every saved-item editor shares: a back arrow, the item's name
/// (edited in place), and a Save button along the top, with [body] below.
///
/// It owns the name. Leaving with unsaved changes (to the name, or to the
/// content as reported by [hasUnsavedContent]) asks whether to save or
/// discard them.
class EditorScaffold extends StatefulWidget {
  const EditorScaffold({
    super.key,
    required this.initialName,
    required this.hasUnsavedContent,
    required this.onSave,
    required this.body,
    this.actions = const [],
  });

  /// The saved name, or null for a new item.
  final String? initialName;

  /// Whether the editor's content changed since the last save.
  final bool Function() hasUnsavedContent;

  /// Saves the item under the given name ("Untitled" if the user left it
  /// blank). The editor should treat its current content as saved.
  final ValueChanged<String> onSave;

  /// Extra app bar buttons, shown before Save.
  final List<Widget> actions;

  final Widget body;

  @override
  State<EditorScaffold> createState() => _EditorScaffoldState();
}

/// The user's answer when leaving with unsaved changes.
enum _LeaveChoice { save, discard }

class _EditorScaffoldState extends State<EditorScaffold> {
  late final _nameController = TextEditingController(text: widget.initialName);

  /// The name as last saved (or as opened), to detect unsaved changes.
  /// Set in [initState], not lazily, so it can't pick up a later edit.
  late String _savedName;

  String get _name => _nameController.text.trim();

  @override
  void initState() {
    super.initState();
    _savedName = _name;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _save() {
    if (_name.isEmpty) _nameController.text = 'Untitled';
    final name = _name;
    widget.onSave(name);
    _savedName = name;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('Saved "$name"')));
  }

  /// Back arrow / system back: leave at once if everything is saved,
  /// otherwise ask first.
  Future<void> _leave() async {
    if (_name != _savedName || widget.hasUnsavedContent()) {
      final choice = await showDialog<_LeaveChoice>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Unsaved changes'),
          content: const Text('Save your changes before leaving?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, _LeaveChoice.discard),
              child: const Text('Discard'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, _LeaveChoice.save),
              child: const Text('Save'),
            ),
          ],
        ),
      );
      if (choice == null || !mounted) return; // cancelled
      if (choice == _LeaveChoice.save) _save();
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Every way back (arrow, Android back gesture) goes through _leave.
    return PopScope<void>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        appBar: AppBar(
          // Always the colour Material uses once content scrolls under the
          // bar, so the bar stands apart from the editor even at the top.
          backgroundColor: theme.colorScheme.surfaceContainer,
          scrolledUnderElevation: 0,
          leading: BackButton(onPressed: _leave),
          centerTitle: true,
          // The usual gaps around the name would cut off even "Untitled" on
          // a narrow phone or with a large font size.
          titleSpacing:
              MediaQuery.widthOf(context) /
                      MediaQuery.textScalerOf(context).scale(1) <
                  360
              ? 0
              : null,
          title: TextField(
            controller: _nameController,
            textAlign: TextAlign.center,
            textCapitalization: TextCapitalization.sentences,
            style: theme.textTheme.titleLarge,
            decoration: InputDecoration(
              hintText: 'Untitled',
              // Faded well below real text so an unnamed item is obvious.
              hintStyle: TextStyle(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.35),
              ),
              border: InputBorder.none,
              isDense: true,
            ),
          ),
          actions: [
            ...widget.actions,
            TextButton(
              onPressed: _save,
              // The bundled font has no bold file, so Flutter synthesises
              // the bold weight.
              child: const Text(
                'Save',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(width: 4),
          ],
        ),
        body: SafeArea(child: widget.body),
      ),
    );
  }
}
