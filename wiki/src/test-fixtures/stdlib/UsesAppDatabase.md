---
type: module
path: "@root/test-fixtures/stdlib/UsesAppDatabase.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, app, database]
aliases: [Uses App Database]
grammar: "[[grammar/pudu]]"
---

# Uses App Database

## Purpose and interface

Executable fixture for `Std.App.Database` with a fake driver that opens no socket. The file header states that preparing is separate from connecting, and that preparing should refuse what is already wrong. `main` checks the bundled connectors, the prepare refusals (unknown scheme, empty text, a pool size of zero or less), configuration lookup with missing and blank settings, the lifecycle (query refused before start, start, double start refused, stop, stop again, query after stop refused, restart), mapped queries (`queryAll`, `queryOne`, `queryOptional`), transactions, row and byte reads, and readiness checks. It records what the fake driver is asked and compares that log.

## Grill Log

- **Q:** Why is a fake driver used instead of a real database? **A:** The file header says preparing is deliberately separate from connecting and opens nothing. A driver is an ordinary value, so the fixture can supply one that records calls and answers from a fixed table.

## Referenced by

[[00-INDEX]]
