---
type: module
path: "@root/test-fixtures/stdlib/UsesFormats2.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, text]
aliases: [Uses Formats 2]
---

# Uses Formats 2

## Purpose and interface

Checks the parsers for the formats a program actually meets: a date with exactly four digits, a record file with line endings in both written forms and an optional final line break, a delimited row scanned against a set of characters, and a quoted field.

## Grill Log

- **Q:** Why exactly four digits for a date? **A:** A shape that resembles the format is not the format, so the year must be the full four digits.

## Referenced by

[[00-INDEX]]
