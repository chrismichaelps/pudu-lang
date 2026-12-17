---
type: module
path: "@root/test-fixtures/stdlib/RejectsForeignReleaseShape.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, foreign, rejection]
aliases: [Rejects Foreign Release Shape]
grammar: "[[grammar/pudu]]"
---

# Rejects Foreign Release Shape

## Purpose and interface

Refusal fixture for a release function with the wrong result type. `pudu_ffi_cpp_box_new` is declared `owned Box by pudu_ffi_cpp_box_read`, and `pudu_ffi_cpp_box_read` returns `Other`, a handle type rather than a number. The file's comment states that a release answering a number is admitted, while a release answering a handle is refused because it would return a resource nobody claims.

## Grill Log

- **Q:** Why admit a release that answers a number but refuse one that answers a handle? **A:** The file comment says a number is discarded after release, while a handle would be a resource returned to nobody.

## Referenced by

[[00-INDEX]]
