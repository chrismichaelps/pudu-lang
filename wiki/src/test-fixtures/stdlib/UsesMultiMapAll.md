---
type: module
path: "@root/test-fixtures/stdlib/UsesMultiMapAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Multi Map All]
---

# Uses Multi Map All

## Purpose and interface

Every export of `Std.MultiMap`, checked against stated groups.

A key holding several values is the whole point, so the difference between counting keys and counting values is checked directly: a map of two keys holding three values between them answers two for one and three for the other, and a function that confused them would be right only when every key held exactly one.

Imports:

- `import Std.Map as Map`
- `import Std.MultiMap as MultiMap`

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** Keys counted apart from the values under them.

## Referenced by

[[Std Map]] · [[Std MultiMap]]
