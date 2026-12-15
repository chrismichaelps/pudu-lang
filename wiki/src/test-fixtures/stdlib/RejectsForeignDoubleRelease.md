---
type: module
path: "@root/test-fixtures/stdlib/RejectsForeignDoubleRelease.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, foreign, rejection]
aliases: [Rejects Foreign Double Release]
grammar: "[[grammar/pudu]]"
---

# Rejects Foreign Double Release

## Purpose and interface

Refusal fixture for releasing one owned foreign handle twice. `main` allocates a box with `pudu_ffi_cpp_box_new`, passes it to `pudu_ffi_cpp_box_delete`, and then passes the same handle to that release again inside `unsafe(foreign)`. An owned handle carries one release, so the second call is refused.

## Grill Log

- **Q:** Why is the second release refused? **A:** The fixture releases the same owned handle twice, and the declaration makes the box a single owned value with one release.

## Referenced by

[[00-INDEX]]
