---
type: module
path: "@root/test-fixtures/stdlib/RejectsForeignTextNone.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, foreign, text, rejection]
aliases: [Rejects Foreign Text None]
grammar: "[[grammar/pudu]]"
---

# Rejects Foreign Text None

## Purpose and interface

Refusal fixture for a library that answers no text where text was declared. The symbol `pudu_ffi_cpp_text_none` backs `fn missing() -> Str`, and `main` binds `missing()` to `text` and reads its length inside `unsafe(foreign)`. The file's comment states that the answer is refused rather than read through, and not quietly turned into the empty string, which is a different answer from no text.

## Grill Log

- **Q:** Why is the absent text not turned into the empty string? **A:** The file comment says the answer is refused rather than read through or made empty, because empty is a different answer from none.

## Referenced by

[[00-INDEX]]
