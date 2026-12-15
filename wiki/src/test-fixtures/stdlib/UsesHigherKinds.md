---
type: module
path: "@root/test-fixtures/stdlib/UsesHigherKinds.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, types]
aliases: [Uses Higher Kinds]
---

# Uses Higher Kinds

## Purpose and interface

Checks a parameter that stands for a container constructor rather than a type, used both as a plain generic and through a trait. Every check goes through a definition that names no container, so one function serves several containers.

## Grill Log

- **Q:** Why is no container named in the definitions? **A:** A function copied for each container would pass each check and prove nothing about the shared definition.

## Referenced by

[[00-INDEX]]
