import 'package:flutter/widgets.dart';

/// Makes a [Listenable] (such as app settings or the saved-table library)
/// available to every widget below it.
///
/// Widgets that read it with [of] rebuild whenever it notifies.
class NotifierScope<T extends Listenable> extends InheritedNotifier<T> {
  const NotifierScope({
    super.key,
    required T super.notifier,
    required super.child,
  });

  /// The nearest [T]; the caller rebuilds whenever it changes.
  static T of<T extends Listenable>(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<NotifierScope<T>>()!.notifier!;

  /// The nearest [T] without subscribing to changes (for event handlers).
  static T read<T extends Listenable>(BuildContext context) =>
      context.getInheritedWidgetOfExactType<NotifierScope<T>>()!.notifier!;
}
