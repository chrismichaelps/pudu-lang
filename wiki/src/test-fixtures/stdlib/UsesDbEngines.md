---
type: module
path: "@root/test-fixtures/stdlib/UsesDbEngines.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, database]
aliases: [Uses Db Engines]
---

# Uses Db Engines

## Purpose and interface

Checks that each bundled engine is made by the factory its kind names and is told apart by its declared capabilities rather than by its name. PostgreSQL states a transaction-scoped advisory lock, SQLite states none, and an application's own engine gets no bundled driver. It also checks the affected-row count and last insert identifier that the SQLite command reports.

## Grill Log

- **Q:** Are engines identified by name or by kind? **A:** By kind. The factory is looked up from the engine constructor and capabilities are compared, so a custom engine with a matching name is not treated as a bundled one.

## Referenced by

[[00-INDEX]]
