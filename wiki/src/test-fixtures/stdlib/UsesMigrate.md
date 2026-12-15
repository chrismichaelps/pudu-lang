---
type: module
path: "@root/test-fixtures/stdlib/UsesMigrate.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Migrate]
---

# Uses Migrate

## Purpose and interface

What a schema change promises.

The decision about what should run is a pure function of what the program holds and what the database reports, so all of it is checked here by comparing values. Only carrying the decision out needs a connection.

Imports:

- `import Std.Db.Migrate {Applied, ArrivedLate, Changed, Repeated, Unnumbered}`
- `import Std.Db.Migrate as Migrate`
- `import Std.Result as Result`

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** Against an empty database everything is pending, in version order.

## Referenced by

[[Std Db Migrate]] · [[Std Result]]
