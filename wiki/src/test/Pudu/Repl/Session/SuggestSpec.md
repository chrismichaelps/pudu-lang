---
type: module
path: "@root/test/Pudu/Repl/Session/SuggestSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, repl, suggest]
aliases: [Repl Suggest Spec]
---

# Repl Suggest Spec

## Purpose and interface

Tests for the REPL's Tab completion of program entries through [[Repl Suggest]]. The spec checks that:

- Tab offers a named receiver's members wherever the receiver stands: in a new binding, inside a call, after a chained call or an index, and after `:type` and `:time`
- a record's fields and an implementation's methods are offered as members
- names, modules, and an imported module's exports are offered where an entry names them
- nothing is offered for a receiver with no known type
- Tab completes an interpolation's expression and nothing in quoted text
- Tab offers a receiver's members in a construct not yet finished

Exports the listed test functions.

## Grill Log

- **Q:** Why is there no case for a binding declared again from itself? **A:** The prompt refuses that declaration (issue "puduci refuses to declare a binding again"), so there is nothing to complete.

## Referenced by

[[test/_MOC]] · [[Repl Suggest]]
