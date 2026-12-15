---
type: module
path: "@root/test-fixtures/stdlib/UsesBench.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, bench]
aliases: [Uses Bench]
grammar: "[[grammar/pudu]]"
---

# Uses Bench

## Purpose and interface

Executable fixture for `Std.Bench`. The readings are built by hand in the `Sample` record, so the fixture does not depend on the clock. It checks the summary fields (best, worst, runs, total, median, mean, spread, and per-run time in microseconds), the too-fast marker for a zero batch, the output text, a sample with no readings, ratios and the margin rule for slower and faster comparisons, the comparison text, the rendering of several reports, and one measured run that checks the count of readings and the batch size.

## Grill Log

- **Q:** Why are the readings hand built instead of timed? **A:** The file comment says a check against the clock would answer differently on a busy machine. Only the shape of the one measurement actually taken is checked.

## Referenced by

[[00-INDEX]]
