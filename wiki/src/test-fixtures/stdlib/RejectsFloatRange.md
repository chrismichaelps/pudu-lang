---
type: module
path: "@root/test-fixtures/stdlib/RejectsFloatRange.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, iteration, rejection]
aliases: [Rejects Float Range]
grammar: "[[grammar/pudu]]"
---

# Rejects Float Range

## Purpose and interface

Refusal fixture for a range over floating-point bounds. The function `walk` runs `for value in I.range(0.0, 2.0)` from `Std.Iter`, with a `display` call in the body. The expected outcome is a type refusal at the range call, because ranges are not defined over `Float` bounds.

## Grill Log

- **Q:** What range bounds are used? **A:** Float literals 0.0 and 2.0 passed to the range function, so the fixture checks that a floating-point range is refused.

## Referenced by

[[00-INDEX]]
