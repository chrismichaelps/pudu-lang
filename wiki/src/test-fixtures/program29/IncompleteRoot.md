---
type: module
path: "@root/test-fixtures/program29/IncompleteRoot.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, program29]
aliases: [Program29 Incomplete Root]
---

# Program29 Incomplete Root

## Purpose and interface

Importer fixture. Imports `User` and `Read` from [[Program29 Incomplete]] and calls `user.read()` in `read`. The call reaches the mismatched impl declared there.

## Grill Log

- **Q:** What is the subject of this fixture? **A:** The call site of a trait method whose impl does not match the trait signature, so the refusal is reported where the method is used.

## Referenced by

[[Program29 Incomplete]]
