import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../models/api_key_store.dart';
import '../models/notifier_scope.dart';

/// Settings row for the Claude API key: shows whether one is set (only its
/// last characters), and opens a dialog to enter, replace, or remove it.
class ApiKeyTile extends StatelessWidget {
  const ApiKeyTile({super.key});

  @override
  Widget build(BuildContext context) {
    final store = NotifierScope.of<ApiKeyStore>(context);
    final hint = store.hint;
    return ListTile(
      leading: const Icon(Icons.key_outlined),
      title: const Text('Claude API key'),
      subtitle: Text(hint == null ? 'Not set. Tap to add one' : 'Set ($hint)'),
      trailing: const Icon(Icons.edit_outlined),
      onTap: () => showDialog<void>(
        context: context,
        builder: (_) => _ApiKeyDialog(store: store),
      ),
    );
  }
}

/// Enter, replace, or remove the key. A saved key is never shown again.
class _ApiKeyDialog extends StatefulWidget {
  const _ApiKeyDialog({required this.store});

  final ApiKeyStore store;

  @override
  State<_ApiKeyDialog> createState() => _ApiKeyDialogState();
}

class _ApiKeyDialogState extends State<_ApiKeyDialog> {
  final _controller = TextEditingController();
  bool _hidden = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    // Copied keys often bring a space or line break along.
    final key = _controller.text.trim();
    final problem = ApiKeyStore.problemWith(key);
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    _run(() => widget.store.save(key), "The key couldn't be saved securely.");
  }

  /// Runs [action], then closes the dialog, or shows [failure] if it throws.
  Future<void> _run(Future<void> Function() action, String failure) async {
    setState(() => _busy = true);
    try {
      await action();
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = failure;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final hint = widget.store.hint;
    return AlertDialog(
      scrollable: true, // leaves room for the keyboard on small phones
      title: const Text('Claude API key'),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Create a key in the Claude Console (platform.claude.com). '
            'Using it is billed to your Console account.',
          ),
          const SizedBox(height: 8),
          const Text(
            kIsWeb
                ? 'In a browser the key is forgotten when you close or '
                      'reload this page.'
                : 'The key is stored encrypted on this device only.',
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            autofocus: true,
            enabled: !_busy,
            // Keep the key out of keyboard suggestions and learning.
            obscureText: _hidden,
            autocorrect: false,
            enableSuggestions: false,
            enableIMEPersonalizedLearning: false,
            decoration: InputDecoration(
              border: const OutlineInputBorder(),
              labelText: hint == null ? 'API key' : 'New API key',
              hintText: 'sk-ant-...',
              errorText: _error,
              errorMaxLines: 3,
              suffixIcon: IconButton(
                tooltip: _hidden ? 'Show key' : 'Hide key',
                icon: Icon(
                  _hidden
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
                onPressed: () => setState(() => _hidden = !_hidden),
              ),
            ),
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            onSubmitted: (_) => _save(),
          ),
        ],
      ),
      actions: [
        if (hint != null)
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: _busy
                ? null
                : () =>
                      _run(widget.store.remove, "The key couldn't be removed."),
            child: const Text('Remove'),
          ),
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _busy ? null : _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}
