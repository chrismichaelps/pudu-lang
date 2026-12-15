---
type: module
path: "@root/test-fixtures/lifecycle/removed/Main.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, lifecycle]
aliases: [Removed Main]
---

# Removed Main

## Purpose and interface

Lifecycle fixture for a program that uses names a later release removed or never had. `main` imports `Shapes` and calls `square`, `missing`, and `area(2)`. The fixture expects the calls to names that no longer exist to be reported.

## Grill Log

- **Q:** What is reported when a program calls a name its module no longer exports? **A:** The fixture makes that call, to `square` and `missing`, and the expectation is a report at the call rather than a run.

## Referenced by

[[architecture/SEMANTICS]]
