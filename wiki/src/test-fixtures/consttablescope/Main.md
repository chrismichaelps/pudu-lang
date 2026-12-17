---
type: module
path: "@root/test-fixtures/consttablescope/Main.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, const, scope]
aliases: [Const Table Scope Main]
---

# Const Table Scope Main

## Purpose and interface

Executable fixture for functions read out of constants in another module. `main` takes each of `Lib`'s stored
functions out of `CHECKS` (two entries), `PAIR`, `LIST`, `HANDLERS` and `MAYBE`, calls each, and counts the ones
whose results match what `Lib` should produce. It also calls its own `helper`, which returns `"main:e"`. The
expected result is 7, one per check.

## Grill Log

- **Q:** Why does `main` declare a `helper` of its own? **A:** It is the same name as the one in `Lib`. The check
  shows that the function from the constant answers with `lib:` while the local call answers with `main:`.

## Referenced by

consttablescope/Lib
