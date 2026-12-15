---
type: module
path: "@root/test-fixtures/language/RejectsOpenInclusiveRange.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, language]
aliases: [Rejects Open Inclusive Range]
---

# Rejects Open Inclusive Range

## Purpose and interface

Rejection fixture for an inclusive range with no end. `main` indexes `values[1..=]`. A plain `..` with no end runs to the end of the value, but `..=` with no end includes nothing in particular, so the fixture expects the form to be refused where it is written.

## Grill Log

- **Q:** Why is `..=` refused when `..` is accepted with no end? **A:** The doc comment states that an inclusive open end has no stated last index, so the refusal is made at the point of the range rather than when the slice is taken.

## Referenced by

[[architecture/SEMANTICS]]
