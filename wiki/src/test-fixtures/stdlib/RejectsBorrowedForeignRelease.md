---
type: module
path: "@root/test-fixtures/stdlib/RejectsBorrowedForeignRelease.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, foreign, rejection]
aliases: [Rejects Borrowed Foreign Release]
grammar: "[[grammar/pudu]]"
---

# Rejects Borrowed Foreign Release

## Purpose and interface

Refusal fixture for a borrowed foreign result that names a release. The function `shared` returns `borrowed Box by deleteBox`, and `deleteBox` is the declared release over `pudu_ffi_cpp_box_delete`. The file's comment states that a result cannot be both kept by the library and released by the program.

## Grill Log

- **Q:** Why is a `by` clause on a borrowed return refused? **A:** A borrowed value stays owned by the library, so the program must not be given a release for it. The `by` clause would give the program a release for something it does not own.

## Referenced by

[[00-INDEX]]
