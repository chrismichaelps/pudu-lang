---
type: module
path: "@root/test-fixtures/stdlib/UsesStatsAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Stats All]
---

# Uses Stats All

## Purpose and interface

Executable fixture for the UsesStatsAll surface of the standard library.

Imports:

- `import Std.Stats as Stats`

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** Spread: population divides by n, sample by n - 1.

## Referenced by

[[Std Stats]]
