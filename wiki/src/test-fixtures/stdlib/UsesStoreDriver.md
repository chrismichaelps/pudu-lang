---
type: module
path: "@root/test-fixtures/stdlib/UsesStoreDriver.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Store Driver]
---

# Uses Store Driver

## Purpose and interface

A person the program keeps.

Imports:

- `import Std.App.Database as Database`
- `import Std.Db.Driver {DollarNumber}`
- `import Std.Db.Driver as Driver`
- `import Std.Db.Postgres as Postgres`
- `import Std.Db.Query as Query`
- `import Std.Db.Repository as Repository`
- `import Std.Db.Store {Refused}`
- `import Std.Db.Store as Store`
- `import Std.Map as Map`
- `import Std.Result as Result`
- `import Std.Sync as Sync`

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** A database that is not started is refused rather than opened.

## Referenced by

[[Std App Database]] · [[Std Db Driver]] · [[Std Db Postgres]] · [[Std Db Query]] · [[Std Db Repository]] · [[Std Db Store]] · [[Std Map]] · [[Std Result]] · [[Std Sync]]
