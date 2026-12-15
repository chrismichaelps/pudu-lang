---
type: module
path: "@root/test-fixtures/stdlib/UsesRepository.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Repository]
---

# Uses Repository

## Purpose and interface

What a program keeps about a person.

Imports:

- `import Std.Db as Db`
- `import Std.Db.Driver as Driver`
- `import Std.Db.Repository {Absent, ManyRows, NoColumn, NoRow, NotCount, NotTruth, NotWhole}`
- `import Std.Db.Repository as Repository`
- `import Std.Option as Option`
- `import Std.Result as Result`

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** A column that is not there and a column that held nothing are different answers. The layer beneath cannot tell them apart, and inheriting that turns a mistyped column name into a data condition found later and somewhere else.

## Referenced by

[[Std Db]] · [[Std Db Driver]] · [[Std Db Repository]] · [[Std Option]] · [[Std Result]]
