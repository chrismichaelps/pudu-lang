---
type: module
path: "@root/test-fixtures/derive/SumMismatch.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, derive, sum]
aliases: [Derive Sum Mismatch]
---

# Derive Sum Mismatch

## Purpose and interface

Executable fixture for a sum strategy whose variants differ in field count. The trait `Peek` has one method, and its
derive strategy for sums runs a compile-time loop over the variants and returns the first field of the first variant
that has one. `Shape` has `Dot` with no fields and `Circle(Int)`. `main` returns `Circle(2).peek() + Dot.peek()`,
which the fixture expects to be `"2"` followed by an empty string for `Dot`.

## Grill Log

- **Q:** Why does a variant with no fields contribute nothing? **A:** The strategy's inner loop has no fields to
  visit for `Dot`, so its result is the empty text that the function returns after the loop.

## Referenced by

derive/StdJsonValue · derive/ExpandLocal
