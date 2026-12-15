---
type: module
path: "@root/test-fixtures/stdlib/UsesMigrateApply.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Migrate Apply]
---

# Uses Migrate Apply

## Purpose and interface

What applying migrations promises, against a real SQLite database.

The plan is checked elsewhere as values. What is checked here is what only a database can show: that a migration and its record commit together, that a failure part way through a migration leaves none of it behind, that a refusal runs nothing at all, and that a second run finds nothing to do.

Imports:

- `import Std.App.Database as Database`
- `import Std.Db.Driver {DollarNumber, IntegerValue, TextValue}`
- `import Std.Db.Driver as Driver`
- `import Std.Db.Migrate {ArrivedLate, Changed, Refused, Unnumbered}`
- `import Std.Db.Migrate as Migrate`
- `import Std.Db.Postgres as Postgres`
- `import Std.Option as Option`
- `import Std.Result as Result`
- `import Std.Sync as Sync`

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** A database that is not started is refused rather than opened.

## Referenced by

[[Std App Database]] · [[Std Db Driver]] · [[Std Db Migrate]] · [[Std Db Postgres]] · [[Std Option]] · [[Std Result]] · [[Std Sync]]
