---
type: module
path: "@root/test/Pudu/Compiler/EntrySpec.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Testing]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, entry, diagnostics]
aliases: [Compiler Entry Spec]
---
# Compiler Entry Spec

`entryProperties` checks [[Compiler Entry]] on parsed and checked modules.

- A parameterless `main` and an `async` `main` each produce no refusals.
- A module with no `main` produces exactly one E2020, located at the module name's span.
- A `main` with parameters produces one E2021, located at that `main`'s name span.
- A library with no `main` still checks with no diagnostics; the entry check is not part of `check`.
- The rendered E2020 diagnostic matches its exact text, including the help line.

Duplicate `main` declarations and `const main` are not asserted here: they belong to E2001 and E1013.

See [[Compiler Entry]] · [[Compiler Literals Spec]] · [[Program Spec]].

## Grill Log

- **Q:** Why assert the rendered text exactly? **A:** The message names the module and the help names the import path. A user reads both, so a drift in either is a visible regression rather than a shape change a structural match would accept.
- **Q:** Why is a library asserted to check clean? **A:** The check is applied only by executing commands. A property that only asserted the refusal would not catch an implementation that moved the check into the checker and rejected libraries.
- **Q:** Why are spans asserted and not only codes? **A:** The diagnostic is useful only at the name it concerns. A correct code at the wrong span would send the reader to the wrong line.
