---
type: module
path: "@root/test-fixtures/stdlib/UsesCallbacks.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, callbacks]
aliases: [Uses Callbacks]
grammar: "[[grammar/pudu]]"
---

# Uses Callbacks

## Purpose and interface

Executable fixture for passing declared functions to standard modules. The file header says a declaration carries no captured environment and runs in the frame of whoever called it, and that a function passed to another module must still reach its own imports and sibling declarations. `main` passes `doubled`, `isEven`, and `smallest` to `List`, `Option`, and `Result` functions, passes `quadrupled`, which calls another declared function, uses a literal, and calls a declaration held in a value. `smallest` uses `Option` and `List` from its own module, which is the case that was once undefined at run time.

## Grill Log

- **Q:** Why does one callback reach for an import of its own module? **A:** The file header says a named function handed to another module once ran without its own imports and reported them as undefined. `smallest` calls `List.minimum` through its module, so a passing check shows the import resolves where it was declared.

## Referenced by

[[00-INDEX]]
