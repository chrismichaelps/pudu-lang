---
type: module
path: "@root/test/Pudu/DecimalLiteralSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, decimal]
aliases: [Decimal Literal Spec]
---

# Decimal Literal Spec

## Purpose and interface

Property tests for the decimal number type. A decimal is a coefficient with a scale. The spec checks:

- literal parsing, including exponents, underscores, and the `d` suffix, and run-time text parsing
- addition and subtraction at the wider of the two scales
- multiplication scale as the sum of operand scales
- equality by numeric value and rendering by scale
- exact division, which either returns a quotient or names why it cannot
- each rounding mode on halves, and on values away from halves
- rounding to a larger scale never changing the number
- division to a stated precision, which fails only on a zero divisor
- conversions to integers and floats

Exports `decimalProperties`.

## Grill Log

- **Q:** Why is equality by value while rendering is by scale? **A:** The type keeps what it stores
  distinct from what it compares, so `1.50d` and `1.5d` are the same number and only the rendered text
  and the scale tell them apart.
- **Q:** Why does exact division report a reason on failure? **A:** A quotient with a factor of three
  in its denominator does not terminate, and a zero divisor has no quotient. The result names which
  case applies, and the stated-precision division is the path that always answers.

## Referenced by

[[00-INDEX]]
