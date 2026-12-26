---
type: module
path: "@root/test-fixtures/stdlib/UsesNormalCases.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, text, generated]
aliases: [Uses Normal Cases]
---

# Uses Normal Cases

## Purpose and interface

Generated test program for the normal forms of [[Std Text Normal]]. `CASES` holds the published cases of the normalization
test file, each as five columns joined by `|`: the source, then its NFC, NFD, NFKC and NFKD forms. Each character is written
as a `\u{...}` escape. `main` returns the number of columns that take another form than the case states.

The file lists the cases of every part of the published file except the part that lists characters one by one. That part
is left out. The file is written by `unicode-tables.py cases DATA`, which reads the published normalization test file from the
directory it is given. The same action writes [[Uses Grapheme Cases]]. The file is not edited by hand. See [[Unicode Tables]].

## Algorithm and invariants

- Each of the five columns of a row is taken in turn as the text. Its NFC and NFD forms are compared with the second and third
  columns when it is one of the first three, and with the fourth and fifth columns when it is one of the last two. Its NFKC
  and NFKD forms are compared with the fourth and fifth columns.
- The count is the number of wrong answers, summed over all rows.

## Failures and negative logic

A column that disagrees adds one to `wrong`, and `main` returns it, which must be zero. The file is regenerated rather than
repaired, so a wrong case is fixed in the tables or in the generator.

## Grill Log

- **Q:** Why generate the cases instead of writing them? **A:** The published file holds a long list of cases, and copying
  them by hand would drop or alter some. The generator reads the same file each time. Resolved 2026-12-25, refs #1386.
- **Q:** Why leave out the part that lists characters one by one? **A:** The generator skips the section headed `@Part1`
  and keeps every other section. The character-by-character listing is not written into the program.

## Referenced by

[[Std Text Normal]] · [[Unicode Tables]] · [[Uses Normal]]
