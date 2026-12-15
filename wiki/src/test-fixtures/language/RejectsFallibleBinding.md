---
type: module
path: "@root/test-fixtures/language/RejectsFallibleBinding.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, language, patterns, refusal]
aliases: [Rejects Fallible Binding]
---

# Rejects Fallible Binding

## Purpose and interface

Rejection fixture for a plain `let` binding whose pattern can fail. `main` writes
`let Some(value) = found`, which has no path for the `None` case. The file expects this to be
refused, since a tag test belongs in a `let ... else` form.

## Grill Log

- **Q:** Where should a pattern that tests a variant be written? **A:** In `let ... else`. The doc
  comment states a binding that takes a value apart has nowhere to go when the pattern does not
  apply.

## Referenced by

[[architecture/SEMANTICS]]
