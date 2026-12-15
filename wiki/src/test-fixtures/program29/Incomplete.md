---
type: module
path: "@root/test-fixtures/program29/Incomplete.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, program29]
aliases: [Program29 Incomplete]
---

# Program29 Incomplete

## Purpose and interface

Provider fixture. Exports `User` and the trait `Read`, whose method takes `self: &Self`. The impl for `User` writes `fn read(self)` with no reference receiver and returns `1`.

## Grill Log

- **Q:** What mismatch does this impl carry? **A:** Its receiver is `self` where the trait declares `&Self`, so the implementation does not match the trait signature. [[Program29 Incomplete Root]] calls it.

## Referenced by

[[Program29 Incomplete Root]]
