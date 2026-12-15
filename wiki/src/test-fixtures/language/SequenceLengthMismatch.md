---
type: module
path: "@root/test-fixtures/language/SequenceLengthMismatch.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, language]
aliases: [Sequence Length Mismatch]
---

# Sequence Length Mismatch

## Purpose and interface

Rejection fixture for a sequence pattern of the wrong length. `main` binds `let [first, second, third] = values` where `values` has two elements. The fixture expects the mismatch to be reported at the binding, beside the pattern the author wrote.

## Grill Log

- **Q:** Where is a length mismatch in a sequence pattern reported? **A:** At the binding. The doc comment states the error is reported where the binding is, with the pattern the reader wrote beside it.

## Referenced by

[[architecture/SEMANTICS]]
