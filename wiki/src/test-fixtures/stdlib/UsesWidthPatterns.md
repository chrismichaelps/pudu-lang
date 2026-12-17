---
type: module
path: "@root/test-fixtures/stdlib/UsesWidthPatterns.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, pattern, integer-width]
aliases: [Uses Width Patterns]
---

# Uses Width Patterns

## Purpose and interface

Fixture for matching integer literals against values of a narrower width. Its exported `main` returns
a total built from weighted checks, each adding a distinct power of two when it passes.

A `case 7` pattern against an `Int8` value must agree with the `==` comparison of the same value and
literal, so the two checks in the first group must both report a match. The fixture also checks a width
nested in a tuple pattern, a width inside a sum variant payload, that a different number does not match,
and that string and character literals still match.

## Grill Log

- **Q:** Why must pattern matching and `==` agree across widths? **A:** Both are asked about the same
  pair of values, so a disagreement would report that one value both equals and does not equal seven.
  The fixture requires both to say yes.
- **Q:** Why is the total a sum of distinct weights rather than a count? **A:** Each check adds a
  different power of two, so a wrong subset of passing checks produces a different total.

## Referenced by

[[Runtime Evaluation Spec]] · Std Int
