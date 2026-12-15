---
type: module
path: "@root/test-fixtures/stdlib/UsesMetrics.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Metrics]
---

# Uses Metrics

## Purpose and interface

What a measurement promises.

The two claims under test are that a set of measurements is a value, so it can be compared, and that the failure that takes down monitoring systems — a metric growing a series per identifier — is refused rather than reached.

Imports:

- `import Std.App.Metrics {Bytes, Count, Counter, Distribution, Gauge, Milliseconds}`
- `import Std.App.Metrics as Metrics`
- `import Std.Option as Option`

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** Everything declared is there, in the order it was declared.

## Referenced by

[[Std App Metrics]] · [[Std Option]]
