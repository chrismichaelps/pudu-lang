---
type: module
path: "@root/test-fixtures/derive/InferredSelection.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, derive, generic]
aliases: [Derive Inferred Selection]
---

# Derive Inferred Selection

## Purpose and interface

Executable fixture for generic functions bounded by the JSON encode and decode traits. The record `Point` derives both.
`back` encodes a value, decodes it back to the type, and encodes the decoded value again, returning the text. `twice`
calls `back` and then `back[T]` with an explicit type argument. `main` applies `back` to an integer, a string twice,
a one-element boolean array and a point, and concatenates the outputs. The fixture checks that the type of `T` is
inferred from the argument where no argument is given.

## Grill Log

- **Q:** Why call one form with an explicit type argument and one without? **A:** The fixture must show both that
  inference selects the right instance and that the explicit form selects the same one.

## Referenced by

derive/ExpandLocal · derive/StdJsonValue
