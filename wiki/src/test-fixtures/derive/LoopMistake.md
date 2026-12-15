---
type: module
path: "@root/test-fixtures/derive/LoopMistake.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, derive, negative]
aliases: [Derive Loop Mistake]
---

# Derive Loop Mistake

## Purpose and interface

Negative fixture for a type error inside a compile-time loop. The derive strategy for `Tag` over records has a
`comptime for` over the integers `1` and `2`, and assigns the integer `1` to a text variable `out` in the loop body.
The checker must refuse the assignment.

## Grill Log

- **Q:** Why is the error reported inside the loop and not after it? **A:** The loop body is checked as code with a
  declared type for each variable, so the assignment is refused where it is written.

## Referenced by

[[Derive Mistake]] · derive/OrdinaryLoop
