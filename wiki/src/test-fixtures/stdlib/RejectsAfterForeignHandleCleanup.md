---
type: module
path: "@root/test-fixtures/stdlib/RejectsAfterForeignHandleCleanup.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, foreign, rejection]
aliases: [Rejects After Foreign Handle Cleanup]
grammar: "[[grammar/pudu]]"
---

# Rejects After Foreign Handle Cleanup

## Purpose and interface

Refusal fixture for a foreign handle that is owned and then left behind. Inside an unsafe foreign block it allocates an owned `Box` through `pudu_ffi_cpp_box_new`, whose declaration names `pudu_ffi_cpp_box_delete` as the release, and then calls `panic` before any release. The fixture exercises the path where control leaves the block with an owned handle still in scope.

## Grill Log

- **Q:** Why does the program panic instead of releasing the box? **A:** The panic stops the program after allocation, so the only cleanup under test is the one the declaration owes. No other release path is present in the file.

## Referenced by

[[00-INDEX]]
