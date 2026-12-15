---
type: module
path: "@root/test-fixtures/program29/HiddenCollision.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, program29]
aliases: [Program29 Hidden Collision]
---

# Program29 Hidden Collision

## Purpose and interface

Refusal fixture. Imports [[Program29 Hidden One]] as `One` and [[Program29 Hidden Two]] as `Two`, then calls `Two.take(One.make())` in `reject`. Both modules declare a private type named `Hidden`.

## Grill Log

- **Q:** Why must this call fail? **A:** The value from `One.make()` is a `One.Hidden`, which is a different type from the `Two.Hidden` that `take` expects, even though the names match.

## Referenced by

[[Program29 Hidden One]] · [[Program29 Hidden Two]]
