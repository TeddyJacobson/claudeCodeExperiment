# Discrete Solver

A Flutter app (web + Android) for working through discrete math problems.

## Current features

- **Truth tables** – add one or more propositions, each in its own field, and get a
  live truth table, with optional intermediate "step" columns and a
  tautology / contradiction / contingency verdict for each proposition.
- **Bottom navigation bar** – the truth table tab, plus a sun/moon button
  that switches between light and dark mode (starts with the phone's
  setting).

Propositions can be typed with a normal keyboard or with the symbol buttons:

| Connective     | Symbol | You can type            |
|----------------|--------|-------------------------|
| Not            | ¬      | `~` `!` `not`           |
| And            | ∧      | `&` `&&` `^` `/\` `and` |
| Or             | ∨      | `\|\|` `\/` `or`        |
| Exclusive or   | ⊕      | `xor`                   |
| Sheffer stroke | ↑      | `\|` `nand`             |
| Implies        | →      | `->` `=>` `implies`     |
| If and only if | ↔      | `<->` `<=>` `iff`       |
| True / False   | T F    | `1` `0` `true` `false`  |

Precedence (tightest first): ¬, then ∧ and ↑, ∨, ⊕, →, ↔. `→` is
right-associative; chains of `↑` are always shown with parentheses.

## Project layout

```
lib/
  main.dart                 App entry point and theme
  logic/                    Pure Dart, no Flutter imports (easy to unit test)
    expression.dart         AST: evaluate, list variables, pretty-print
    lexer.dart              Text -> tokens (accepts many notations)
    parser.dart             Tokens -> AST (recursive descent)
    parse_exception.dart    Error with line/column info
    truth_table.dart        Builds and classifies truth tables
  ui/
    screens/                Full pages
    widgets/                Reusable pieces (proposition field, symbol bar, table)
test/                       Unit tests (logic/) and widget tests (ui/)
```

## Running

```sh
flutter run -d chrome        # web
flutter run                  # attached Android device / emulator
flutter test                 # run the tests
```
