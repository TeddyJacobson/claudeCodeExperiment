import 'package:flutter/widgets.dart';

import 'notifier_scope.dart';
import 'saved_argument.dart';
import 'saved_library.dart';

/// Every saved argument (Direct Proof Solver), kept on the device.
///
/// Widgets read it with [ArgumentLibrary.of] and rebuild when it changes.
class ArgumentLibrary extends SavedLibrary<SavedArgument> {
  /// An in-memory library that is not saved (the default for tests).
  ArgumentLibrary([Iterable<SavedArgument> arguments = const []])
    : super('saved_arguments', SavedArgument.fromJson, arguments);

  /// The app's library (provided by a [NotifierScope] at the root).
  static ArgumentLibrary of(BuildContext context) =>
      NotifierScope.of<ArgumentLibrary>(context);

  /// The saved arguments; every later change is saved too.
  static Future<ArgumentLibrary> load() async {
    final library = ArgumentLibrary();
    await library.restore();
    return library;
  }

  /// The saved arguments whose proof was written by Claude.
  List<SavedArgument> get provedByClaude => [
    for (final argument in items)
      if (argument.proof?.byClaude ?? false) argument,
  ];

  /// Removes the proofs Claude wrote, keeping the arguments themselves.
  void removeClaudeProofs() =>
      saveAll([for (final argument in provedByClaude) argument.withoutProof()]);
}
