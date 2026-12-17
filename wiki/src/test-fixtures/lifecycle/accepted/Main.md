---
type: module
path: "@root/test-fixtures/lifecycle/accepted/Main.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, lifecycle]
aliases: [Accepted Main]
---

# Accepted Main

## Purpose and interface

Lifecycle fixture for a program that uses a module with lifecycle annotations and reports no error. `main` imports `Shapes` and returns `Shapes.circle(1)`, which is an unstable function. The directory name marks the case as one expected to pass.

## Grill Log

- **Q:** Is calling an unstable function from another module accepted? **A:** In this fixture it is: `circle` is marked `@unstable("shapes")` and the program calls it without error.

## Referenced by

[[architecture/SEMANTICS]]
