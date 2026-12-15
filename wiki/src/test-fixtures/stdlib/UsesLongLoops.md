---
type: module
path: "@root/test-fixtures/stdlib/UsesLongLoops.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, control flow]
aliases: [Uses Long Loops]
---

# Uses Long Loops

## Purpose and interface

Checks loops whose length is set by their work, a counted loop and a cursor scan. The compile-time bound applies to constants folded during compilation, while a run of the program is bounded only by the machine.

## Grill Log

- **Q:** Is a loop in a program bounded? **A:** Not by a fixed count. A file of any size needs more steps than a constant could allow, so the bound applies only to compile-time evaluation.

## Referenced by

[[00-INDEX]]
