import 'dart:async';

import 'package:discrete_math_solver/logic/proof_search.dart';
import 'package:discrete_math_solver/ui/utils/background_search.dart';

/// Runs before every test file. Widget tests use a fake clock that never
/// waits for real background work, so they search directly.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  findProofInBackground = (premises, conclusion, limit) async =>
      searchForProof(premises, conclusion, limit: limit);
  await testMain();
}
