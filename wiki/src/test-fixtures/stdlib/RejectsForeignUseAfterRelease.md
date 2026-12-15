---
type: module
path: "@root/test-fixtures/stdlib/RejectsForeignUseAfterRelease.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, foreign, rejection]
aliases: [Rejects Foreign Use After Release]
grammar: "[[grammar/pudu]]"
---

# Rejects Foreign Use After Release

## Purpose and interface

Refusal fixture for reading a foreign handle after its owned release. `main` allocates a box with `pudu_ffi_cpp_box_new`, releases it with `pudu_ffi_cpp_box_delete`, and then passes the same handle to `pudu_ffi_cpp_box_read` inside `unsafe(foreign)`. A handle is not usable once its release has been called, so the read is refused.

## Grill Log

- **Q:** What is read after the release? **A:** The same handle passed to a read function after the release call, so the use after release is the case refused.

## Referenced by

[[00-INDEX]]
