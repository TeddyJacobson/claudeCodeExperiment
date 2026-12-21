import 'package:flutter/widgets.dart';

/// [name] cut to at most [maxLength] characters, ending in "..." when cut.
///
/// Counts user-perceived characters (so emoji are never split) and uses
/// three plain periods: the app font draws the single "…" character at
/// mid-height, which looks out of place after text.
String shortenName(String name, {int maxLength = 100}) {
  final characters = name.characters;
  if (characters.length <= maxLength) return name;
  return '${characters.take(maxLength).toString().trimRight()}...';
}
