---
type: module
path: "@root/test-fixtures/stdlib/RejectsForeignCrossingShapes.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, foreign, rejection]
aliases: [Rejects Foreign Crossing Shapes]
grammar: "[[grammar/pudu]]"
---

# Rejects Foreign Crossing Shapes

## Purpose and interface

Refusal fixture for foreign declarations whose shapes cannot cross the boundary. It declares records of 32 and 33 `Int8` fields, a record with a void field, a record wrapping a `Box` handle, a call with 32 and 33 `Int8` arguments, a void argument, and a wide record argument and result. The 32-field record and 32-argument call are the exact limits; the 33-field record, 33-argument call, void field, and wrapped handle are the refused forms.

## Grill Log

- **Q:** Which sizes are on each side of the boundary? **A:** Each limit is paired with a case one field or argument larger, so the count at the edge is the thing refused.

## Referenced by

[[00-INDEX]]
