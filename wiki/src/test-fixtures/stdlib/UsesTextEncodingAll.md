---
type: module
path: "@root/test-fixtures/stdlib/UsesTextEncodingAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Text Encoding All]
---

# Uses Text Encoding All

## Purpose and interface

The fixture's `main` returns the count of held assertions about [[Std Text Encoding]].

Covers: every encoding both ways, marks, damaged input read strictly and lossily, and `guess`.

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** Each fact is a call whose answer the module
  defines, and the count drops when an assertion is removed, so the spec fails.

## Referenced by

[[Std Text Encoding]] · [[Library Spec]]
