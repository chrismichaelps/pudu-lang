---
type: module
path: "@root/test-fixtures/stdlib/RejectsForeignInvalidUtf8.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, foreign, text, rejection]
aliases: [Rejects Foreign Invalid Utf8]
grammar: "[[grammar/pudu]]"
---

# Rejects Foreign Invalid Utf8

## Purpose and interface

Refusal fixture for text returned from native code that is not valid UTF-8. The foreign function `invalid` returns `Str` from the symbol `pudu_ffi_cpp_invalid_utf8`, and `main` takes its length inside `unsafe(foreign)`. The expected outcome is a refusal at the boundary, before the length is read.

## Grill Log

- **Q:** Where is the UTF-8 check applied? **A:** To the text returned by the foreign symbol, before its length is read, which is the refusal the fixture expects.

## Referenced by

[[00-INDEX]]
