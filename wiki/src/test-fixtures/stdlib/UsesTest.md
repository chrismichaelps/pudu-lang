---
type: module
path: "@root/test-fixtures/stdlib/UsesTest.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Test]
---

# Uses Test

## Purpose and interface

What a suite promises, checked by comparing reports rather than by reading output — which is possible only because running a suite is a pure function from a value to a value.

The cases weighted here are the ones a test framework gets wrong: a failure that does not say what it expected, a count that loses nested groups, a pending check quietly counted as a pass, and a property that reports the value it happened to generate instead of the smallest one that fails.

Each check answers 1, so the total names how many held.

Imports:

- `import Std.Decimal as Decimal`
- `import Std.Test.Property as Property`
- `import Std.Test as Test`

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** A failure says what it expected and what it found, which is the whole difference between a suite and a counter.

## Referenced by

[[Std Decimal]] · [[Std Test Property]] · [[Std Test]]
