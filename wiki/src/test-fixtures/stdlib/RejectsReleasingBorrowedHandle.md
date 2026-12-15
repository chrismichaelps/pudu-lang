---
type: module
path: "@root/test-fixtures/stdlib/RejectsReleasingBorrowedHandle.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, foreign, rejection]
aliases: [Rejects Releasing Borrowed Handle]
grammar: "[[grammar/pudu]]"
---

# Rejects Releasing Borrowed Handle

## Purpose and interface

Refusal fixture for passing a borrowed foreign handle to a release. The function `shared` returns `borrowed Box`, `newBox` returns `owned Box by deleteBox`, and `main` passes the borrowed result to `deleteBox` inside `unsafe(foreign)`. The file comment states that the library still uses what it returned, so the call is refused before native code is entered, and that a function is a release only because a `by` clause names it.

## Grill Log

- **Q:** Why is the refusal made before native code runs? **A:** The file comment says the library is still using the borrowed value, so releasing it would free something the program never owned. Checking before entry keeps that release from reaching the library.

## Referenced by

[[00-INDEX]]
