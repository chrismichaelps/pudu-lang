---
type: module
path: "@root/test-fixtures/lifecycle/use/Main.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, lifecycle]
aliases: [Use Main]
---

# Use Main

## Purpose and interface

Lifecycle fixture for uses of deprecated and unstable declarations. It imports `Shapes` both whole and with `{area}`, declares a deprecated `legacy` that calls the deprecated `square`, and uses the unstable `Circle` type and `circle` function from `main`. It also reads the deprecated constant `SIDE`.

## Grill Log

- **Q:** Is a deprecated use inside a deprecated declaration reported? **A:** No. The doc comment states such a use is not warned, and `legacy` calls `Shapes.square` on that basis.

## Referenced by

[[architecture/SEMANTICS]]
