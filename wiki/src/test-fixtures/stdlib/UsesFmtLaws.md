---
type: module
path: "@root/test-fixtures/stdlib/UsesFmtLaws.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, text, laws]
aliases: [Uses Fmt Laws]
---

# Uses Fmt Laws

## Purpose and interface

Checks the laws of [[Std Fmt]] over ranges rather than at chosen values. `main` returns the number
of laws that did not hold, which must be exactly zero. Placement is checked for every body in a
small set, every alignment, and every pair of widths from 0 to 14. Numerals are checked for a set
of values that includes the least `Int`, in bases 2, 8, 10 and 16.

## Grill Log

- **Q:** Why check laws rather than expected strings? **A:** Because a wrong branch in placement or
  in the digit handling fails for some width or some value that a fixed list would not pick. _Rationale:_
  the ranges cover the cases where width, length and the sign interact, and a single count keeps the
  failure visible in the protocol spec. _Rejected:_ a handful of expected strings, which pass for
  the values chosen and miss the rest.

## Referenced by

[[Protocol Evaluation Spec]] · [[UsesFmt]] · [[Std Fmt]]
