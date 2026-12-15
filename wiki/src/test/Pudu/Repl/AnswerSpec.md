---
type: module
path: "@root/test/Pudu/Repl/AnswerSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, repl]
aliases: [Repl Answer Spec]
---

# Repl Answer Spec

## Purpose and interface

Tests for the answers the interactive session prints. Output is captured by redirecting the standard output
handle to a temporary file, and the original handle is restored even when the command fails. The spec checks that:

- a type query on an expression with only a warning still reports its type, and an invalid query quotes the
  submitted line with the interactive location
- rendering a large value truncates arrays and long strings when truncation is on, and shows them in full when it is off
- browsing a standard module shows its header, its functions section, a function signature, and its doc comment
- the state report separates bindings, declarations, imports, and the current settings

Exports `answerProperties`.

## Grill Log

- **Q:** Why does a warning not suppress the type of an expression? **A:** A warning reports a valid
  program that the author may want to fix, not an invalid one. The type is still well defined, so the answer
  reports it along with the warning.
- **Q:** Why is the output captured through the standard output handle rather than a return value? **A:** The
  answer commands write directly to the terminal, so capturing the handle tests the text the reader sees,
  not a value that is later formatted differently.

## Referenced by

[[00-INDEX]]
