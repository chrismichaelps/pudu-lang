---
type: module
path: "@root/test-fixtures/derive/ExpandLocal.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, derive]
aliases: [Derive Expand Local]
---

# Derive Expand Local

## Purpose and interface

Executable fixture for a local derive strategy. The trait `Describe` has one method, and two derive strategies
implement it: one for records, which prints the type name and each field, and one for sums, which prints the matched
variant and its fields. Both use compile-time loops over the metadata of the type. `Point` derives the record form,
and `Shape` derives the sum form. `main` concatenates the results for `Point`, `Dot`, `Circle(3)` and `Rect`, giving
`Point x=1 y=2; Dot; Circle 3; Rect w=4 h=5`.

## Grill Log

- **Q:** Why is the field loop restricted to fields whose type shows? **A:** The record strategy carries a
  `where F: Show` filter, so only fields with a display form are printed and others are skipped without an error.

## Referenced by

derive/InferredSelection · derive/ShowChars
