---
type: module
path: "@root/website/playground/examples/04-numbers.pudu"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, website, playground, example]
aliases: [Playground Example Numbers]
---

# Playground Example Numbers

## Purpose and interface

Shows the numeric types: fixed-width `UInt8` with wrapping (`&+`) and saturating (`+|`) operators,
narrowing through `fromBigInt` that answers an option, binary `Float64` against exact `Decimal`
sums and rounding with `HalfEven`, and an arbitrary-size `BigInt` factorial.

## Grill Log

- **Q:** Why is plain `+` left out of the overflow lines? **A:** The example's comment states that
  plain `+` stops the program on overflow; the wrapping and saturating operators are used because
  the program asks for that behaviour explicitly.
- **Q:** Why is money computed as `Decimal` rather than `Float64`? **A:** The example prints
  `0.1 + 0.2` both ways to show that `Decimal` keeps the digits that were written.

## Referenced by

website/playground/examples/03-shapes · website/playground/examples/05-text
