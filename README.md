# Propositional Logic Solver

A Flutter app for Android phones that helps you work through propositional
logic problems. The web build still works but is secondary.

## Current features

- **Saved truth tables** – the Truth Table tab lists every saved table
  (name and when it was last edited, newest first) under a "Create new"
  button. Tap one to open it; swipe it left to delete it (with Undo).
  Tables are saved on the device.
- **Truth table editor** – back arrow, the table's name (editable), and a
  Save button along the top. Leaving with unsaved changes asks whether to
  save or discard them. Add one or more propositions, each in its own
  field, and get a live truth table, with optional intermediate "step"
  columns and a verdict (tautology, contradiction, or contingency) for each
  proposition. The whole page scrolls, so any number of propositions fits on
  a phone, and wide tables scroll sideways. Scrollbars stay visible when
  there is more. A proposition can have up to 250 characters, and a table up
  to 12 variables.
- **Direct Proof Solver** – a tab with the same saved list, "Create new"
  button, swipe-to-delete, and editor frame as the Truth Table tab. Enter
  any number of premises and one conclusion, in fields that work like the
  truth table's (symbol buttons, live parse errors). Saving keeps them,
  along with the proof (and Claude's explanation of it) if there is one,
  for when the argument is reopened.

  **Generate proof** checks the argument with a truth table: an invalid
  argument gets a counterexample (truth values that make every premise
  true and the conclusion false), and a valid one gets a step-by-step proof
  table (step, statement, and justification) using the standard rules of
  inference and replacement, found by the search described
  [below](#how-the-proof-search-works).
  The **Rules** button (book icon) lists every rule the solver can use.

  Proofs are direct: each line follows from earlier ones, with no
  assumptions (no conditional proof or proof by contradiction). An
  argument with no premises, or one whose proof is very long, may be
  reported valid with no proof found, since the search gives up after one
  minute or a set number of formulas, whichever comes first. Arguments
  that chain several ↔ or ⊕ together are the most likely to go unproved,
  even at the highest limit of 20,000 formulas: regrouping `p ⊕ q ⊕ r` as
  `q ⊕ r ⊕ p` is one example. A single ↔ or ⊕ is usually fine. The tests
  re-check every proof step by step with an independent checker
  (`checkProof`) and check every rule against truth tables.
- **Bottom navigation bar** – Truth Table, Direct Proof, and Settings
  tabs.
- **Tutorial** – the first time the app opens, a welcome is followed by three
  popups that point at the tabs in turn, saying what each is for and what
  its limits are.
- **Settings** – theme (Light, Dark, or System to follow the phone) and
  whether truth values show as T/F or 1/0. The 1/0 choice applies to the
  table values, column headers, result labels, and the True/False symbol
  buttons. **Proof Search Limit** sets how many formulas the proof search
  tries before it gives up. All settings are saved on the device and
  restored at launch. Settings also has **Delete all truth tables** and
  **Delete all arguments**, which warn that the data will be permanently
  lost before deleting anything.
- **Gen AI features** – off by default. Turning them on in
  Settings adds a place to enter your own Claude API key (from the
  [Claude Console](https://platform.claude.com)), and these options:
  - **Explain proofs** – adds an **Explain proof** button under each
    proof. Claude then explains the steps in plain language. It is only
    asked when you tap the button, and each answer uses a little of your
    API credit.
  - **Find proofs with** Solver or Claude – Solver is the built-in search.
    With Claude, **Generate proof** has Claude write the proof instead,
    using the same rules and shown in the same table, marked as deduced
    by Claude because its steps may be wrong. Validity is always checked
    with a truth table. Turning Gen AI features off removes saved proofs
    that Claude wrote (after a warning).
  - **Compare the solver and Claude** – has both prove the same five arguments
    and shows how long each took, whether every step of its proof was
    correct, and how many steps it has. Claude's times include the trip
    over the internet.
- **Syntax help** – the ? button in either editor lists every connective
  and the ways to type it.

Everything is stored only on the device. The app goes online only when you
tap a button that asks Claude, which sends that argument or proof and your
API key to the Claude API. Settings and saved items use
`shared_preferences`. The Claude API key is kept apart: on Android it is
encrypted with a key held by the Android Keystore
(`flutter_secure_storage`) and left out of backups, and on the web it is
never saved, only kept until the page closes.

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

## How the proof search works

The Direct Proof Solver uses a variation on
[Dijkstra's algorithm](https://en.wikipedia.org/wiki/Dijkstra%27s_algorithm),
the classic way to find the shortest route on a map. Here the places are
formulas, the premises are the starting points, and every use of a rule is a
road to another formula.

1. Every formula the search can reach gets a score: the steps taken to reach
   it plus its size (how many variables, constants, and connectives it has).
2. The formula with the lowest score is tried next. Every rule is applied to
   it, which reaches more formulas.
3. This repeats until there is a proof, or until the search runs out of time
   or reaches the **Proof Search Limit** in Settings.

It differs from the textbook algorithm in a few ways:

- A rule can need two lines, so a formula's step count is one more than the
  step counts of all the lines it uses added together. For example, if Q and R
  each take 1 step, Q ∧ R takes 1 + 1 + 1 = 3.
- Dijkstra's algorithm would score by steps alone. Adding the size means short
  formulas, which are the most useful, don't have to wait behind long ones.
- So that long formulas still get a turn, pieces of the argument count as
  size 1, and every fifth formula is picked by its steps alone.
- A short search backward from the conclusion comes first. Reaching any of
  the formulas it finds completes the proof.

The search goes on for a while after its first proof to look for a shorter one,
but the proof it shows may still not be the shortest, mainly because:

- **Size is part of the score.** A longer proof made of short formulas can be
  found before a shorter proof made of long ones.
- **Shared steps are counted more than once.** If R and S both come from Q,
  the steps to reach Q count toward R and again toward S, so R ∧ S looks longer
  than it is. The search may then prefer a proof that is actually longer.

Counting shared steps exactly would mean remembering many different ways to
reach every formula, not just the best one, which could take an enormous amount
of memory.

## Project layout

```
lib/
  main.dart                 Entry point: loads saved data, sets up themes
  logic/                    Pure Dart, no Flutter imports (easy to unit test)
    expression.dart         AST: evaluate, list variables, pretty-print
    lexer.dart              Text -> tokens (accepts many notations)
    parser.dart             Tokens -> AST (recursive descent)
    parse_exception.dart    Error with column info
    truth_table.dart        Builds and classifies truth tables
    validity.dart           Valid / invalid (with counterexample) check
    rules.dart              Rules of inference and replacement
    proof.dart              A proof, and the checker that judges one
    proof_search.dart       Finds proofs (a variation on Dijkstra's
                            algorithm)
  ai/
    claude_client.dart      Asks the Claude API a question
    proof_explainer.dart    What Claude is told when explaining a proof
    proof_writer.dart       What Claude is told when writing a proof
    comparison.dart         Times and scores the solver and Claude
  ui/
    screens/                Full pages (home shell with nav bar, the
                            shared saved list, truth table and argument
                            editors, settings, and solver vs Claude)
    widgets/                Reusable pieces (editor frame, proposition
                            field and field list, symbol bar, truth table
                            and ruled tables, proof result, scroll view,
                            settings rows, syntax help and rules dialogs,
                            and tutorial)
    models/                 UI state and saved data (proposition fields,
                            app settings, the API key, a generic
                            saved-item library with one subclass per
                            feature, and device storage)
    theme/                  Colours and fonts
    utils/                  Small helpers (background search, text insertion,
                            T/F highlighting, number and "last edited"
                            formatting, shortening long names, and room for
                            text)
assets/                     Bundled fonts (with licences) and the app icon
tool/                       One-off scripts (font metric patch)
test/                       Tests of the logic, the Claude calls (with a
                            stand-in for Claude), and the UI
```

## Running

```sh
flutter run                  # attached Android device / emulator
flutter run -d chrome        # web
flutter test                 # run the tests
```
