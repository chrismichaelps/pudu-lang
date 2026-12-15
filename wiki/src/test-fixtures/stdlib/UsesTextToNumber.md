---
type: module
path: "@root/test-fixtures/stdlib/UsesTextToNumber.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, language, text, numeric]
aliases: [Uses Text To Number]
---

# Uses Text To Number

## Purpose and interface

Executable fixture for `toInt`, `toFloat`, and `toDecimal` on text. Its `main` returns 14 held
assertions: signs and leading zeros; `Int`'s exact bounds and one past each; refusals for empty text,
a bare sign, surrounding space, separators, a point, a radix prefix, and non-ASCII digits; floats with
a leading or trailing point, exponents, `0.1`, a subnormal, and refusals of overflow, `inf`, `nan`,
a bare point or exponent, a second point, space, and a comma; decimals keeping their scale and
refusing separators and space; and writing then reading answering the value written.

## Grill Log

- **Q:** Why are toInt, toFloat and toDecimal checked together? **A:** They share the same text-reading rules, so one fixture pins the accepted and refused forms of each.
- **Q:** Why are refused texts asserted as refusals? **A:** A text that is not a number must return the refusal, not a guessed value, so each refusal is an explicit held assertion.

## Referenced by

[[Eval Builtin TextNumber]] · [[Runtime Evaluation Spec]]
