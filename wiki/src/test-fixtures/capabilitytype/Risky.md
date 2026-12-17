---
type: module
path: "@root/test-fixtures/capabilitytype/Risky.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, unsafe, capability]
aliases: [Capability Type Risky]
---

# Capability Type Risky

## Purpose and interface

Defines the unsafe functions used by `capabilitytype/Main`: `stepped`, marked `unsafe(raw)`, which adds one, and
`blanket`, marked with the blanket `unsafe` form, which adds two. The text is identical to the same-named module in
the escape fixture.

## Grill Log

- **Q:** Why is this module a copy of the escape fixture's module? **A:** Each fixture is self-contained, so one
  fixture's failure cannot depend on the other's module changing.

## Referenced by

capabilitytype/Main · capabilityescape/Risky
