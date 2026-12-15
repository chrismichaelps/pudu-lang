---
type: module
path: "@root/examples/db/Orm.pudu"
fidelity: Active
domain: "[[Examples]]"
subsystem: "[[Std Db]]"
grammar: "[[grammar/pudu]]"
tags: [module, example, database]
aliases: [Orm]
---

# Orm

## Purpose and interface

Example program for the query builder `Std.Db.Query` and the row mapper `Std.Db.Repository`. Its `main` runs
about two dozen checks. Built statements are compared with their exact text, identifier guards are
checked against hostile names, and the mapper is run over a result written in the program. The
mapper's NULL and missing-column behavior is checked exactly. A final `portability` step runs the same
built statement against SQLite in both `$1` and `?` spellings, using the database that `Orders.pudu`
leaves behind. If that file is absent the step is skipped and reports zero.

## Grill Log

- **Q:** Why check the statement text exactly instead of only running it? **A:** A built statement is text
  that a reader sees in logs during an incident, so the program compares it to the written form. Running it
  against a backend is a separate check in `portability`.
- **Q:** Why are both placeholder spellings run? **A:** SQLite accepts `$N` as well as `?`, so running
  only `$1` would not show that the builder works for a backend that takes only `?`.

## Referenced by

examples/README · [[Orders]] · [[Reports]]
