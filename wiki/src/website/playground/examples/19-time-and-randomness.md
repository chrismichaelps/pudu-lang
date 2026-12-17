---
type: module
path: "@root/website/playground/examples/19-time-and-randomness.pudu"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, website, playground, example]
aliases: [Playground Example Time and Randomness]
---

# Playground Example Time and Randomness

## Purpose and interface

Uses `Std.Time` on a fixed instant (1 March 2024, noon UTC) to add three days and five hours,
format the result as RFC 3339, describe the gap between two instants, and parse `2024-02-29`.
`Std.Random` runs from a fixed seed, so each draw from `between`, `pick`, and `shuffle` is the
same on every run. `Time.elapsed` reads the clock and is reported last.

## Grill Log

- **Q:** Why is the instant a constant rather than the current time? **A:** The output must be the
  same on every run; the clock is read only for the final elapsed line, which the comment marks as
  varying.
- **Q:** Why a seeded generator rather than `Random.fromClock()`? **A:** The comment states that a
  seed gives the same numbers, which is what a test needs; the clock form is named as the alternative.

## Referenced by

website/playground/examples/18-concurrency · website/playground/examples/20-derives
