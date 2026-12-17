---
type: module
path: "@root/test-fixtures/stdlib/UsesAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, imports]
aliases: [Uses All]
grammar: "[[grammar/pudu]]"
---

# Uses All

## Purpose and interface

Small fixture that uses four standard modules in one `main`. It imports `Std.Char`, `Std.Option`, `Std.Result`, and `Std.Text`. The function sums the digits of `"a1b2c3"` through `Char.toDigit` and `Option.unwrapOr`, wraps the total in a `Result`, and adds `Text.countOccurrences("banana", "an")`. The return value is the digit total plus 2.

## Grill Log

- **Q:** Why keep one fixture that touches four modules? **A:** The fixture is a single-file check that the four imports resolve together in one program. A failure in any of them changes the returned number.

## Referenced by

[[00-INDEX]]
