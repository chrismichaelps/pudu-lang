---
type: module
path: "@root/test-fixtures/stdlib/UsesColumn.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, collections, columns]
aliases: [Uses Column]
grammar: "[[grammar/pudu]]"
---

# Uses Column

## Purpose and interface

Executable fixture for `Std.Column`, a typed column with null tracking. Helper functions run workflows for integer and float columns: appends with nulls, reads, null checks, sums, minimum and maximum over mixed rows, filters and projections, empty and all-null columns, element-wise addition, bitmap algebra (AND, OR, NOT, popcount) over filter masks, sorting with binary search and gather in both kinds. `main` adds checks for empty columns, out-of-range reads, and then runs the helpers. An all-null column answers zero for sums and none for minimum and maximum.

## Grill Log

- **Q:** What does an aggregate return for a column with no valid values? **A:** The helpers check that the sum of an empty or all-null column is zero and that its minimum and maximum are absent. A missing extreme is reported as none rather than as a stored value.

## Referenced by

[[00-INDEX]]
