---
type: module
path: "@root/test-fixtures/stdlib/UsesDecimal.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, numeric]
aliases: [Uses Decimal]
---

# Uses Decimal

## Purpose and interface

Checks decimal arithmetic for exactness: adding tenths gives the number written, scale is kept apart from value, multiplication and division are exact, the rounding modes disagree on halves, signed modes follow the number line, a zero divisor fails, conversions round trip, and exponents stay within range.

## Grill Log

- **Q:** Why a decimal type rather than a binary float? **A:** The property checked is that adding tenths gives the number written, which a binary float cannot give.

## Referenced by

[[00-INDEX]]
