# Propositional Logic Solver

A Flutter app for working through propositional logic problems. Android (portrait
only) is the main target; the web build still works but is secondary.

## Current features

- **Truth tables** – add one or more propositions, each in its own field, and get a
  live truth table, with optional intermediate "step" columns and a
  tautology / contradiction / contingency verdict for each proposition.
  The whole page scrolls, so any number of propositions fits on a phone;
  wide tables scroll sideways. Scrollbars stay visible when there is more.
- **Bottom navigation bar** – Truth Table and Settings tabs. Switching
  tabs keeps what you typed.
- **Settings** – theme (Light, Dark, or Default to follow the phone) and
  whether truth values show as T/F or 1/0. The 1/0 choice applies to the
  table values, column headers, summary chips and the True/False symbol
  buttons. Both settings are saved on the device and restored at launch.
- **Syntax help** – the ? button lists every connective and the ways to
  type it.

Propositions can be typed with a normal keyboard or with the symbol buttons:

| Connective     | Symbol | You can type            |
|----------------|--------|-------------------------|
| Not            | ¬      | `~` `!` `not`           |
| And            | ∧      | `&` `&&` `^` `/\` `and` |
| Or             | ∨      | `\|\|` `\/` `or`        |
| XOR            | ⊕      | `xor`                   |
| NAND (Sheffer) | ↑      | `\|` `nand`             |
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
    parse_exception.dart    Error with column info
    truth_table.dart        Builds and classifies truth tables
  ui/
    screens/                Full pages (home shell with nav bar, truth
                            table, settings)
    widgets/                Reusable pieces (proposition field, symbol bar,
                            table, scroll view, syntax help dialog)
    models/                 UI state (proposition fields, saved app settings)
    theme/                  Colours and fonts
    utils/                  Small helpers (text insertion, T/F highlighting)
assets/                     Bundled fonts (with licences) and the app icon
tool/                       One-off scripts (font metric patch)
test/                       Unit tests (logic/) and widget tests (ui/)
```

## Running

```sh
flutter run                  # attached Android device / emulator
flutter run -d chrome        # web
flutter test                 # run the tests
```
