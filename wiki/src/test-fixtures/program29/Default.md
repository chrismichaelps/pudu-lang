---
type: module
path: "@root/test-fixtures/program29/Default.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, program29]
aliases: [Program29 Default]
---

# Program29 Default

## Purpose and interface

Importer fixture. Imports `User` and `Label` from [[Program29 A]] and calls `user.label()` in `label`. The call resolves to the default body that [[Program29 A]] declares for `Label`.

## Grill Log

- **Q:** Where does the returned string come from? **A:** From the default body of `Label` in [[Program29 A]], because the impl for `User` there is empty.

## Referenced by

[[Program29 A]]
