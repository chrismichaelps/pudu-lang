---
type: module
path: "@root/test-fixtures/stdlib/UsesMessagePackAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses MessagePack All]
---

# Uses MessagePack All

## Purpose and interface

The fixture's `main` returns the count of held assertions about [[Std MessagePack]].

Covers: shortest form at every width edge, every refusal, the depth limit, and the three timestamp forms.

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** Each fact is a call whose answer the module
  defines, and the count drops when an assertion is removed, so the spec fails.

## Referenced by

[[Std MessagePack]] · [[Library Spec]]
