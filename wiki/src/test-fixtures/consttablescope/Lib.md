---
type: module
path: "@root/test-fixtures/consttablescope/Lib.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, const, scope]
aliases: [Const Table Scope Lib]
---

# Const Table Scope Lib

## Purpose and interface

Module whose exported constants hold functions. It has private helpers `helper`, `integral`, `tag` and `nonEmpty`,
exported `startsX`, and a private `viaSiblings` that calls both `nonEmpty` and `startsX`. The constants are
`CHECKS` (a map from label to check function), `PAIR`, `LIST`, `HANDLERS` (a record with a `render` field), and
`MAYBE` (an option). Each stores a function that calls private helpers of this module. The importing module
declares its own `helper`, so the fixture verifies that a stored function still reaches this module's helper.

## Grill Log

- **Q:** Why do the constants wrap functions that call private helpers? **A:** A function read out of a constant
  must resolve names in the module that declared the constant, not in the module that reads it.

## Referenced by

consttablescope/Main
