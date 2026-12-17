---
type: module
path: "@root/test-fixtures/stdlib/UsesViewBoundaries.pudu"
fidelity: Active
tags: [module, fixture, stdlib]
aliases: [UsesViewBoundaries]
---
# UsesViewBoundaries

## Purpose and interface
Span overflow and snapshot checks; exhaustive small layout oracles; checked multidimensional slicing; alignment and lazy pool capacity/reset.
The exported main returns four successful groups; a false assertion aborts with its group name.

## Algorithm and invariants
Exercise the actual shipped public modules. Extreme Int inputs must refuse through Option,
without arithmetic diagnostics. Mutating an Array preserves a previously retained view.
Compare layout certificates against independently enumerated positions for all small two-dimensional shapes and strides.
Byte operations use code-unit indices, including continuation bytes; text slicing still validates scalar boundaries.
Invalid copy requests must preserve the complete destination.

## Resolved Grill Log
Use explicit expected values and an independent small layout oracle, rather than repeat the implementation.
Check successful and refused requests in both evaluators. Do not infer resource identity from block coordinates.

## Grill Log

- **Q:** Why are span overflows and snapshots checked as their own cases? **A:** An overflow at a span edge is the defect most likely to pass silently, so it gets its own held check.
- **Q:** Why are small layout oracles checked exhaustively? **A:** Every small layout is compared with an independent answer, so a boundary that only breaks for one size is still caught.

## Referenced by
[[Program View Spec]] · [[C++ Inspired View Coverage]]
