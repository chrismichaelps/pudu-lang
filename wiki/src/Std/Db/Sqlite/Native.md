---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Db/Sqlite/Native.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, db, sqlite, native]
aliases: [Std Db Sqlite Native]
---

# Std Db Sqlite Native

## Purpose and interface

The SQLite driver: a foreign binding to the system SQLite library, wrapped in a session that
caches prepared statements.

- Foreign binding `pudu_sqlite`: opens, prepares, binds, steps and reads columns, plus blob,
  backup, serialize and WAL checkpoint calls. Handles are owned by the binding and released by
  `releaseDatabase`, `finalize` and `releaseBlob`.
- `type Session = { database, cache, capacity }`; `open(path, flags, capacity)`, `close(session)`.
- Running statements: `perform` (positional), `performNamed` (`:name`, `@name`, `$name`),
  `performMany`, `execScript`, `expand`.
- Maintenance: `waitWhenBusy`, `walCheckpoint`, `isReadOnly`, `releaseMemory`, `serialize`,
  `deserialize`, `clearStatementCache`.
- Open flags `OPEN_READONLY`, `OPEN_READWRITE`, `OPEN_CREATE`, `OPEN_URI`; checkpoint modes
  `CHECKPOINT_PASSIVE` through `CHECKPOINT_TRUNCATE`.
- `STATUS_MEANINGS` maps primary result codes to driver error categories.

## Grill Log

- **Q:** Why does a full statement cache empty itself rather than evict one entry?
  **A:** The cache is not ordered. Emptying it when it reaches capacity keeps the bookkeeping to one
  map, and a working set larger than the capacity costs one preparation per statement, the same as
  no cache.
- **Q:** Why are a lock that outlasted the busy wait and a constraint violation filed under their own
  categories?
  **A:** Those are the two failures a program most often handles differently from any other, so each
  gets a category a caller can match on instead of a number.
- **Q:** Why is a decimal parameter refused rather than bound?
  **A:** SQLite has no lossless native decimal type, so binding one would silently choose a
  representation. The error asks the caller to pick one explicitly.

## Referenced by

[[Standard Library]]
