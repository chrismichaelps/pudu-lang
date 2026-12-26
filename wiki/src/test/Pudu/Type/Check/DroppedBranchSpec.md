---
type: module
path: "@root/test/Pudu/Type/Check/DroppedBranchSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, type-checker, dropped]
aliases: [Type Check Dropped Branch Spec]
---

# Type Check Dropped Branch Spec

## Purpose and interface

Tests for dropped values. Where nothing reads a value, branches need not agree, and a call at the end of a `-> ()` body needs no name for its answer. Where something reads the value, the branches still must agree.

The module exports `droppedBranchProperties`, a list of named properties for the test runner. Each program is checked for its diagnostic codes, and the effects test is run by the evaluator.

## Algorithm and invariants

- Branches of a statement that differ in type are accepted, across `match`, `if`, `else if`, `if let`, loop bodies, and a match inside a loop.
- A `-> ()` body that ends in a call, a `match`, or an `if` is accepted. A function literal declared `-> ()` inside a body is accepted the same way.
- A plain value in a dropped position is reported: `W3004` for a value in a dropped branch, `W3002` for a discarded collection result, and `E3001` for a non-unit final value in a `-> ()` body.
- A branch whose value is bound by `let` must still agree, so the program reports `E3001`.
- Every effect in a dropped branch runs, in order, and the statement answers `()`.

## Failures and negative logic

A property fails when a program reports a different set of codes from the one expected. A clean program is expected to report no codes.

## Grill Log

- **Q:** Why accept branches that differ in type when the statement is dropped? **A:** A dropped value has no reader, so no type must agree with another. _Rationale:_ requiring agreement would reject programs whose meaning is clear. _Rejected:_ requiring a `let _` binding for each discarded value. Resolved 2026-12-25.
- **Q:** Why does a value that is bound still need agreement? **A:** Once something reads the value, its type is the one the program uses. _Rationale:_ the rule covers only what is dropped. Resolved 2026-12-25.

## Referenced by

[[Type Check Discard Spec]] · [[Syntax Dropped]] · [[src/test/_MOC]]
