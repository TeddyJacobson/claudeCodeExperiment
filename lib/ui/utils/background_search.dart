import 'package:flutter/foundation.dart';

import '../../logic/expression.dart';
import '../../logic/proof.dart';
import '../../logic/proof_search.dart';

/// Runs [findProof] without freezing the app, which a high limit otherwise
/// would for several seconds. Tests swap in a direct call.
Future<Proof?> Function(
  List<Expression> premises,
  Expression conclusion,
  int limit,
)
findProofInBackground = searchInBackground;

/// The real [findProofInBackground].
Future<Proof?> searchInBackground(
  List<Expression> premises,
  Expression conclusion,
  int limit,
) async {
  // Web pages have no background threads for this, so there the page does
  // freeze; at least let it show that it is searching first.
  if (kIsWeb) await Future<void>.delayed(const Duration(milliseconds: 50));
  return compute(_search, (premises, conclusion, limit));
}

Proof? _search((List<Expression>, Expression, int) argument) =>
    findProof(argument.$1, argument.$2, limit: argument.$3);
