---
type: module
path: "@root/test-fixtures/stdlib/UsesTextCaseAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Text Case All]
---

# Uses Text Case All

## Purpose and interface

The fixture's `main` returns the count of held assertions about [[Std Text Case]].

Covers: word splitting and every spelling, empty and non-ASCII names.

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** Each fact is a call whose answer the module
  defines, and the count drops when an assertion is removed, so the spec fails.

## Referenced by

[[Std Text Case]] · [[Library Spec]]
