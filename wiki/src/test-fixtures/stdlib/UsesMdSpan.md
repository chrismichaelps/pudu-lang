---
type: module
path: "@root/test-fixtures/stdlib/UsesMdSpan.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, data structure]
aliases: [Uses Md Span]
---

# Uses Md Span

## Purpose and interface

Checks the multi-dimensional view module: row-major and column-major layouts, reads at a coordinate, slicing, rank zero, refusals of bad shapes, empty views, explicit strides and walking the elements.

## Grill Log

- **Q:** What is a view of a fixed dimension? **A:** A view of one item with no dimensions remaining, which the rank-zero check covers.

## Referenced by

[[00-INDEX]]
