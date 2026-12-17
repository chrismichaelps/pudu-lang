---
type: module
path: "@root/test-fixtures/stdlib/UsesCsv.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, csv, io]
aliases: [Uses Csv]
grammar: "[[grammar/pudu]]"
---

# Uses Csv

## Purpose and interface

Executable fixture for `Std.Csv`. The file header names three things beyond splitting on commas: quoted fields, a quote inside one, and a separator or newline that a quoted field holds. The checks cover plain rows with and without a final newline, carriage-return line endings, empty fields, quoted separators and newlines, doubled quotes, an unterminated quoted field with its start position, a custom separator and a multi-character one, tables with a header row (names, rows, columns, records, and rendering back out), refusal of a ragged row, writing with quoting only where needed, a large file of 20000 rows, record-at-a-time folding over a file on disk, and an unreadable file reported as a read failure. The file writes its test data to a fresh temporary directory and removes it afterwards.

## Grill Log

- **Q:** Why is an unterminated quoted field kept as its own refusal? **A:** The file header says it is the one failure a reader cannot guess its way out of, and the refusal names the position where the field began. A ragged row is a different problem, so it has its own error.

## Referenced by

[[00-INDEX]]
