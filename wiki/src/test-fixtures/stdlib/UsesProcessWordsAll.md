---
type: module
path: "@root/test-fixtures/stdlib/UsesProcessWordsAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Process Words All]
---

# Uses Process Words All

## Purpose and interface

The fixture's `main` returns the count of held assertions about [[Std Process Words]].

Covers: quoting, splitting, both problems, and a round trip.

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** Each fact is a call whose answer the module
  defines, and the count drops when an assertion is removed, so the spec fails.

## Referenced by

[[Std Process Words]] · [[Library Spec]]
