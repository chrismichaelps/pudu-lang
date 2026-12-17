---
type: module
path: "@root/test-fixtures/stdlib/UsesDbRow.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, database]
aliases: [Uses Db Row]
---

# Uses Db Row

## Purpose and interface

Checks row reading against a result set built in this file rather than from a database. It covers the four cases a query meets when a schema changes: a missing column, a row past the end, a null where a value was wanted, and a value of the wrong kind.

## Grill Log

- **Q:** Why build the result set in the fixture? **A:** A program decides what a row means without a connection open, so the answers for missing and null values can be pinned directly.

## Referenced by

[[00-INDEX]]
