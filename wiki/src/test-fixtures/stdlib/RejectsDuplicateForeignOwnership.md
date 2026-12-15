---
type: module
path: "@root/test-fixtures/stdlib/RejectsDuplicateForeignOwnership.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, foreign, rejection]
aliases: [Rejects Duplicate Foreign Ownership]
grammar: "[[grammar/pudu]]"
---

# Rejects Duplicate Foreign Ownership

## Purpose and interface

Refusal fixture for two owned foreign results taken in one unsafe block. The function `pudu_ffi_cpp_box_shared` returns `owned Box by pudu_ffi_cpp_box_shared_release`, and `main` calls it twice, binding `first` and `second`. Each owned result owes the declared release, so the fixture names the ownership duplication that the boundary must refuse.

## Grill Log

- **Q:** What does the fixture take from the library? **A:** Two owned results from one declaration in one scope, each of which owes the declared release, so the duplicate ownership is the case refused.

## Referenced by

[[00-INDEX]]
