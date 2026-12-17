---
type: module
path: "@root/test-fixtures/lifecycle/compat/Shapes.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, lifecycle]
aliases: [Compat Shapes]
---

# Compat Shapes

## Purpose and interface

Lifecycle fixture for a module at a later release, read by a compatibility check. It declares `area` with a second parameter, a deprecated `perimeter` with a version and message, a `circle` stabilized in `0.2.0`, and a `volume` added in `0.2.0`. The module carries `@since("0.1.0")`.

## Grill Log

- **Q:** Does a deprecation require a replacement name? **A:** No. `perimeter` carries a version and a message and no `@use_instead`, which the fixture uses to show that form.

## Referenced by

[[architecture/SEMANTICS]]
