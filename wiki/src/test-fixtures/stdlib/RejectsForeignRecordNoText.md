---
type: module
path: "@root/test-fixtures/stdlib/RejectsForeignRecordNoText.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, foreign, text, rejection]
aliases: [Rejects Foreign Record No Text]
grammar: "[[grammar/pudu]]"
---

# Rejects Foreign Record No Text

## Purpose and interface

Refusal fixture for a foreign record whose text field is missing. The record `Labelled` has `label: Str` and `count: UInt64`, and the symbol `pudu_ffi_cpp_labelled_none` returns it. `main` reads `missing().label.length()` inside `unsafe(foreign)`. The library answers no text where the record declares text, so the field is refused.

## Grill Log

- **Q:** What does the fixture read? **A:** The label field of a record the library answers without text, read inside unsafe foreign code, so the absent text in a record field is the case refused.

## Referenced by

[[00-INDEX]]
