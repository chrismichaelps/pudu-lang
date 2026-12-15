---
type: module
path: "@root/test-fixtures/language/RejectsTextRange.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, language]
aliases: [Rejects Text Range]
---

# Rejects Text Range

## Purpose and interface

Rejection fixture for a range whose ends are text. `main` binds `"a".."z"` and calls `length()`. A range counts, so its ends must be whole numbers, and the fixture expects the text ends to be refused.

## Grill Log

- **Q:** Why must range ends be whole numbers? **A:** The doc comment states a range counts, so its ends are whole numbers; text ends have no count between them.

## Referenced by

[[architecture/SEMANTICS]]
