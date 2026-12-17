---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Decimal.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, decimal, numeric, money]
aliases: [Std Decimal]
---

# Std Decimal

## Purpose and interface

Base-ten arithmetic helpers for the `Decimal` type, which keeps its scale (the number of fractional
digits it was written with).

- `type Rounding = Up | Down | Ceiling | Floor | HalfUp | HalfDown | HalfEven`; `defaultRounding()`
  is `HalfEven`.
- Construction and text: `zero`, `one`, `fromInt`, `parse`, `parseOr`, `toText`, `toInt`,
  `toFloat64`, `scale`.
- Predicates and sign: `isZero`, `isNegative`, `abs`, `negate`, `signum`, `max`, `min`.
- Rounding: `round`, `roundHalfEven`, `truncate`, `floor`, `ceiling`, `rescale`.
- Division: `divide(left, right, digits, mode)` returns `None` only for a zero divisor;
  `divideHalfEven`, `percentOf`.
- Aggregates: `sum`, `product`, `mean`.

## Grill Log

- **Q:** Why is there no conversion from `Float64`?
  **A:** A binary float that prints as `0.1` is not the number `0.1`. Allowing the conversion would
  import the error the type exists to avoid, so text is the only source.
- **Q:** Why is half-even the default rounding?
  **A:** It does not accumulate bias across many roundings, so a total computed in one order matches
  the same total computed in another.
- **Q:** Why does `rescale` round rather than refuse a value with more digits?
  **A:** A monetary amount is normalised to a stated scale, so the function makes the decision with
  the default mode and the caller reads the answer at that scale.

## Referenced by

[[Standard Library]]
