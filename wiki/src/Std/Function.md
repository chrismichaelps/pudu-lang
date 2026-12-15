---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Function.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, function, combinators]
aliases: [Std Function]
---

# Std Function

## Purpose and interface

Combinators over ordinary functions.

- Identity and constants: `identity`, `constant`.
- Argument handling: `flip`, `partial`, `on`.
- Composition: `compose` (right to left), `pipe` (left to right), `pipe3`, `applyTo`, `apply`.
- Repetition: `twice`, `times(count, f, value)`, `until(limit, holds, f, value)`, `fixpoint(limit, f, seed)`.

The repeating forms take a bound on the number of steps, and exhausting that bound returns the
value reached so far.

## Grill Log

- **Q:** Why do `until` and `fixpoint` take a step limit?
  **A:** A strict program cannot recover from a condition that never holds, so the bound makes a
  non-terminating search return its last value instead of running forever.
- **Q:** Why is `compose` written with the outer function first?
  **A:** `compose(f, g, x)` is `f(g(x))`, matching how the mathematical form is written. `pipe` takes
  the reverse order for a reader following data from left to right.

## Referenced by

[[Standard Library]]
