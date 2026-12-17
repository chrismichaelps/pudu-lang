---
type: module
path: "@root/test-fixtures/stdlib/UsesCharAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, char]
aliases: [Uses Char All]
grammar: "[[grammar/pudu]]"
---

# Uses Char All

## Purpose and interface

Executable fixture for every export of `Std.Char`. The file header states that each predicate is asked on a character that holds and one that does not, and that overlapping classes are kept apart: a letter is not a number, an ASCII letter is not every letter, and a space is both a separator and whitespace. It covers digits in base 10, 16, and 8 with their numeric values, letter and alphanumeric classes, case predicates and conversion, ASCII and Latin-1 ranges, whitespace and separators, punctuation, symbols, printable and control characters, identifier characters, code points in both directions, and conversion to text.

## Grill Log

- **Q:** Why does each predicate get a refusing case as well as an accepting one? **A:** The file header says a predicate is only worth its name if it also refuses. A predicate that always answers true would pass an accepting-only check.

## Referenced by

[[00-INDEX]]
