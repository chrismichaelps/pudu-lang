---
type: module
path: "@root/test-fixtures/stdlib/UsesSlotMapAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, slotmap]
aliases: [Uses Slot Map All]
grammar: "[[grammar/pudu]]"
---

# Uses Slot Map All

## Purpose and interface

Executable fixture for [[Std SlotMap]]. It answers how many of its 19 assertions held, and the spec
[[Json Change Spec]] compares that count with 19.

Imports:

- `import Std.SlotMap as SlotMap`

The check runs a pseudo-random sequence of insertions, updates and removals against a plain list
that records what each key ever given out should find. After each step every key is asked again, and
each removed key must find nothing even when its slot has been taken by a later insertion. The
sequence is seeded, so the run is the same on every build.

## Grill Log

- **Q:** Why compare against a plain list rather than hand-written cases? **A:** The generation rule
  matters most when slots are reused in an order no one writes by hand. A reference list that records
  every key and its expected item checks each step against the same answer the map should give.
- **Q:** Why is the sequence seeded? **A:** A fixed seed makes a failure reproducible from the step
  number, which the counterexample names.

## Referenced by

[[Std SlotMap]] · [[Json Change Spec]]
