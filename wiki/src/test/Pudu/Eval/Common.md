---
type: module
path: "@root/test/Pudu/Eval/Common.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, evaluation, helper]
aliases: [Eval Common]
---

# Eval Common

## Purpose and interface

Shared runners for evaluation tests. Each runner wraps an expression or statement list in a
generated entry function, compiles the buffer, and evaluates it. The result is either the rendered
value or the list of diagnostic codes from the failed compile or run.

Runners:

- `evaluate`, `evaluateWith`, and `evaluateStatements` evaluate an expression with optional declarations
  and leading statements
- `evaluateAsyncWith` wraps the expression in an asynchronous entry returning a result
- `codesOf` and `codesOfConstant` return only the diagnostic codes, for an expression inside a function
  or a constant declaration
- `outcomeOf` and `outcomeOfWithEntry` return the full evaluation outcome
- `escapeForSource` escapes a file path for embedding in a source string

Exports the functions above.

## Grill Log

- **Q:** Why does the buffer always begin with a module header and wrap code in an entry function?
  **A:** The compiler accepts only a module, and evaluation starts from a named entry, so each test
  input is turned into the smallest complete program that the real pipeline accepts.
- **Q:** Why is the failure output a list of codes rather than the messages? **A:** Codes are stable
  identifiers, so a test asserting a failure names the code it expects and does not depend on wording.

## Referenced by

[[00-INDEX]]
