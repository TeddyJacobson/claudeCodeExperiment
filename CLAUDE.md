# Propositional Logic Solver – working notes for Claude

- Flutter app, targets **Android (portrait) first, web second**; no
  iOS/desktop folders.
- Keep `lib/logic/` pure Dart (no Flutter imports) so it stays unit-testable;
  UI lives in `lib/ui/screens` and `lib/ui/widgets`.
- Comment code where it helps a reader (doc comments on public APIs, the
  "why" for non-obvious logic).
- Refactor when a new feature reasonably belongs inside an existing function
  or class instead of duplicating logic.
- Every new feature gets tests under `test/`; run `flutter analyze` and
  `flutter test` before committing.
- The user prefers token-efficient work: no unnecessary subagents or
  heavyweight exploration.
