---
type: module
path: "@root/test-fixtures/folded/Main.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, folding, constants]
aliases: [Folded Main]
grammar: "[[grammar/pudu]]"
---

# Folded Main

## Purpose and interface

Executable fixture for compile-time folding of module constants. The module declares constants of
each primitive and composite type (`Int`, `UInt8`, `BigInt`, `Float`, `Decimal`, `Str`, `Char`, a
record, a sum type, a tuple, an array, a map and a function value) and a `comptime fn` that sums a
range. `main` returns the number of held checks, one per constant, so a wrong fold changes the count.

## Grill Log

- **Q:** Why is `sumTo` evaluated again at run time when `TOTAL` is already folded? **A:** The module
  comment states that plain-data constants are bound from the fold at link time, while a function
  carries the environment it was made in, so it is evaluated again.

## Referenced by

[[Testing]]
