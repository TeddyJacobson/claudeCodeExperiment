import 'package:flutter/foundation.dart';

import '../../logic/expression.dart';
import '../../logic/proof_search.dart';

/// Runs [findProof] without freezing the app, which high limits otherwise
/// would for several seconds. Tests swap in a direct call.
Future<Proof?> Function(
  List<Expression> premises,
  Expression conclusion,
  SearchLimits limits,
)
findProofInBackground = searchInBackground;

/// The real [findProofInBackground].
Future<Proof?> searchInBackground(
  List<Expression> premises,
  Expression conclusion,
  SearchLimits limits,
) async {
  // Web pages have no background threads for this, so there the page does
  // freeze; at least let it show that it is searching first.
  if (kIsWeb) await Future<void>.delayed(const Duration(milliseconds: 50));
  return compute(_search, (premises, conclusion, limits));
}

Proof? _search((List<Expression>, Expression, SearchLimits) argument) =>
    findProof(argument.$1, argument.$2, limits: argument.$3);
