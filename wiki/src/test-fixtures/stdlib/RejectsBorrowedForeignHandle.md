---
type: module
path: "@root/test-fixtures/stdlib/RejectsBorrowedForeignHandle.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, foreign, rejection]
aliases: [Rejects Borrowed Foreign Handle]
grammar: "[[grammar/pudu]]"
---

# Rejects Borrowed Foreign Handle

## Purpose and interface

Refusal fixture for a foreign function that returns a handle type with no ownership marker. `pudu_ffi_cpp_box_null` is declared as `-> Box` with no `owned`, `borrowed`, or `counted` qualifier, and `main` returns 0 without calling it. The expected outcome is a declaration-level refusal.

## Grill Log

- **Q:** Why is a bare handle return under test? **A:** The declaration gives no ownership qualifier and nothing in the program uses the result, so the fixture checks that the bare form is refused at the declaration.

## Referenced by

[[00-INDEX]]
