---
type: module
path: "@root/test-fixtures/stdlib/RejectsForeignNullHandle.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, foreign, rejection]
aliases: [Rejects Foreign Null Handle]
grammar: "[[grammar/pudu]]"
---

# Rejects Foreign Null Handle

## Purpose and interface

Refusal fixture for a null owned handle. The function `pudu_ffi_cpp_box_null` returns `owned Box by pudu_ffi_cpp_box_delete`, and `main` returns that value from `unsafe(foreign)`. The library answers a null pointer, which cannot be claimed as an owned resource, so the call is refused.

## Grill Log

- **Q:** What is returned? **A:** The null owned handle itself, passed straight back from unsafe foreign code, so the refusal concerns the null owned return.

## Referenced by

[[00-INDEX]]
