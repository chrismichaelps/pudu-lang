---
type: module
path: "@root/test-fixtures/thirdparty/Sqlite.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, foreign, sqlite, binding]
aliases: [Sqlite]
---

# Sqlite

## Purpose and interface

Foreign-binding fixture against the system SQLite library. A `foreign "sqlite3"` block declares the
signatures of the functions used: open, close, exec, prepare, finalize, step, the column readers, and the
library version. No shim is written and no header is read.

The exported `main` returns `Int32`. It prints the library version and fails with status 1 if it is empty.
It opens an in-memory database, creates a two-row table, prepares a `select` that sums one column and takes
the maximum of another, steps once, and writes `sum=` and `max=` with the values read back. Any failed step
in that sequence exits with status 1.

The declarations depend on two boundary forms. `open` returns its handle through an out parameter declared
`owned ... by close`, and `prepare` returns its statement the same way, `by finalize`. The release
functions answer `Int32`, so a boundary that admits only void results cannot bind this library.

## Grill Log

- **Q:** Why is the handle returned through an out parameter rather than as a result? **A:** SQLite's open
  call writes its handle into a slot the caller provides, so the binding has to model that shape to reach
  the database at all.
- **Q:** Why open an in-memory database? **A:** The fixture needs no file on disk and leaves nothing behind
  after the run.

## Referenced by

Foreign Interface · [[Runtime Evaluation Spec]]
