---
type: module
path: "@root/test-fixtures/stdlib/UsesBorrowedForeignHandle.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, foreign, borrowed]
aliases: [Uses Borrowed Foreign Handle]
grammar: "[[grammar/pudu]]"
---

# Uses Borrowed Foreign Handle

## Purpose and interface

Executable fixture for a borrowed foreign handle. The library function `shared` returns the same static box every time and is declared `-> borrowed Box`. Inside `unsafe(foreign)` the fixture takes two borrowed results, reads each with `readBox` (expected value 11), and checks that the native destruction count from `deletes` is unchanged. Nothing in the program releases a borrowed value. `main` returns the number of checks that held.

## Grill Log

- **Q:** Why does the fixture compare the destruction count before and after instead of checking for an error? **A:** The file header says reading a borrowed handle must not release it. The destruction count is the only observable that shows whether a release happened, so the check reads that count.

## Referenced by

[[00-INDEX]]
