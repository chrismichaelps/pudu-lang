---
type: module
path: "@root/test/Pudu/Repl/Session/LookupSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, repl, lookup]
aliases: [Repl Session Lookup Spec]
---

# Repl Session Lookup Spec

## Purpose and interface

Tests for the names the prompt describes from what a session imports and what the compiler provides. The
spec answers through [[Repl Answer]]'s `answerNamed` with the [[Repl Lookup]] functions `documented`,
`informed` and `instancesOf`. The spec checks that:

- a qualified name follows its alias, and a full module path reaches the same declaration whether or not
  the session imported that module
- a plain name does not reach a module imported without naming the name, and an unknown alias or module
  answers with the missing text rather than a guess
- a name the compiler provides, such as `print` or `Option`, is described from the checker's tables, with
  its cases and methods listed for a provided type
- a declaration in the session shadows a provided name in the documentation answer
- the implementations listed for a provided type carry only the markers the compiler grants it, and an
  implementation from a loaded module is listed with the module it comes from
- `usesOf` lists each line that reads a name, in the loaded file and in the entered text, and a name local to one
  function is not listed; a name that is in scope and read nowhere gives an empty list, and a name the session does not hold gives `Nothing`

Exports `lookupProperties`, a list of named properties the spec runner checks.

## Grill Log

- **Q:** Why compile a full module path that the session has not imported? **A:** The reader names the module
  in the question, and the answer should describe it without changing the session. The test checks that the
  answer for an aliased name and for the full path agree, and that an empty session answers the same way.
  _Rationale:_ an answer must not alter what later entries compile against.
- **Q:** Why does the plain-name check use `sum` rather than a qualified name? **A:** A plain name is the case
  where a private import could answer for a name the session cannot write, so the test asserts that it
  reports missing.

## Referenced by

[[src/test/_MOC]] · [[Repl Lookup]] · [[Repl Answer]] · [[Repl Uses]]
