---
type: module
path: "@root/test-fixtures/stdlib/RejectsTextToNumberMisuse.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, language, diagnostics]
aliases: [Rejects Text To Number Misuse]
---

# Rejects Text To Number Misuse

## Purpose and interface

Must-fail fixture: `"8080".toInt()` bound as `Int` is `E3001` (it is an `Option`), and
`toFloat(10)` is `E3003`.

## Grill Log

- **Q:** Why must the result of `toInt()` be matched rather than bound as Int? **A:** `toInt()` returns an Option, so binding it as Int is refused with `E3001`.
- **Q:** Why is `toFloat(10)` a separate refusal? **A:** It takes text, so an integer argument is refused with `E3003`.

## Referenced by

[[Standard Library Program Spec]] · [[Type Check Rule]]
