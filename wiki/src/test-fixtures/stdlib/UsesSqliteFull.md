---
type: module
path: "@root/test-fixtures/stdlib/UsesSqliteFull.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Sqlite Full]
---

# Uses Sqlite Full

## Purpose and interface

What SQLite can do through the driver, against a real database: each check counts once, so the answer is how many held.

Imports:

- `import Std.Bytes as ByteSeq`
- `import Std.Db.Driver as Driver`
- `import Std.Db.Driver {IntegerValue, TextValue, BytesValue, NullValue}`
- `import Std.Db.Sqlite as Sqlite`
- `import Std.Env as Env`
- `import Std.Fs as Fs`
- `import Std.Option as Option`
- `import Std.Result as Result`

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** A write says how many rows it changed and which rowid it inserted; a read says neither.

## Referenced by

[[Std Bytes]] · [[Std Db Driver]] · [[Std Db Sqlite]] · [[Std Env]] · [[Std Fs]] · [[Std Option]] · [[Std Result]]
