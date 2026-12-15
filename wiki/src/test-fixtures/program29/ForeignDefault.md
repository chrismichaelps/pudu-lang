---
type: module
path: "@root/test-fixtures/program29/ForeignDefault.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, program29]
aliases: [Program29 Foreign Default]
---

# Program29 Foreign Default

## Purpose and interface

Importer fixture. Imports `User` from [[Program29 Foreign Target]] and `Label` from [[Program29 Trait Source]], then calls `user.label()` in `label`. The implementation is in another module, so the default body comes from the trait's own module.

## Grill Log

- **Q:** Whose default body answers the call? **A:** The default body of `Label` declared in [[Program29 Trait Source]], since the impl in [[Program29 Foreign Target]] is empty.

## Referenced by

[[Program29 Foreign Target]] · [[Program29 Trait Source]]
