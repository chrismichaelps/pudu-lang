---
type: module
path: "@root/test-fixtures/stdlib/KeyedInvariants.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, collections]
aliases: [Keyed Invariants]
grammar: "[[grammar/pudu]]"
---

# Keyed Invariants

## Purpose and interface

Executable fixture for the keyed runtime behind `Std.Map` and `Std.Set`. `main` runs about twenty independent checks: keys come back sorted whatever the insertion order, two maps with equal entries compare equal, a repeated key keeps the later value, removing an absent key leaves the map unchanged, merge lets the right map win, values follow key order, the empty map answers nothing, sets hold members once in order, the three set operations against an empty set answer the other side, tuple keys order by their parts, and iteration and folding visit each entry once. Each passing check adds one to the total.

## Grill Log

- **Q:** Why does a repeated key in `Map.fromPairs` take the later value instead of adding a second entry? **A:** The map stores one entry per key, so the later pair replaces the earlier one. Merge follows the same rule, with the right-hand map winning, because an override is written after the value it replaces.

## Referenced by

[[00-INDEX]]
