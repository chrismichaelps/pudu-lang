---
type: module
path: "@root/lib/Std/Db/Sqlite.pudu"
fidelity: Active
tags: [module, stdlib, database, sqlite]
aliases: [Std Db Sqlite]
---
# Std Db Sqlite

## Purpose and interface
A real SQLite implementation of [[Std Db Driver]]. `driver` advertises `sqlite` and question-mark
placeholders. `connect` accepts `sqlite::memory:` or `sqlite:/path/to/file.db` (also relative paths).
The suffix is a literal filename, not a libpq or SQLite file URI; NUL, empty paths, file: names and
query/fragment syntax are refused. Each client owns one serialized connection; capacity is a
positive upper bound, so even a larger requested capacity uses one connection. The driver states
engine `Sqlite`, no advisory lock, no skipped rows, and a clock expression that reads the database's own Julian day as
whole microseconds since the epoch. Its capabilities carry no skip suffix, because one writer at a time holds the file.

Also exported: the defaults `DEFAULT_WAIT_MILLISECONDS`, `DEFAULT_BUSY_MILLISECONDS` and `DEFAULT_STATEMENT_CACHE`, and the names `Begin`, `Journal`, `Locator`, `Options`, `options` and `savepoint`.

## Algorithm and ownership
A mutex covers complete prepare/bind/step/finalize operations and shutdown. An optional-handle cell
closes admission before release. Typed failures finalize statements and preserve SQLite status.
Exactly one SQL command is accepted; parameters bind by ordinal index with exact arity. NULL,
text, Int64, Float64 and Bytes bind natively; booleans bind as integer zero/one. Decimal is refused
rather than converted to lossy binary float. Returned SQLite storage classes remain typed. Text
bytes undergo explicit UTF-8 validation. Every query is fully materialized; row streaming and
cross-call transaction ownership are not promised by the shared Client API.

## Resolved Grill Log
- **Q:** Open several independent memory databases to satisfy pool capacity? **A:** No; serialize one connection.
- **Q:** Interpolate parameters into SQL? **A:** No; bind prepared statement slots.
- **Q:** Silently coerce exact Decimal to floating point? **A:** No; return unsupported.
- **Q:** Drop statement ownership after a typed decode failure? **A:** No; always finalize before returning.
- **Q:** Branch on a driver's name to decide behavior? **A:** No. Engines are dispatched by kind through a factory table, and behavior by stated capability, not by driver name.

## Grill Log

- **Q:** Why does a connection wait for another connection's lock instead of failing at once?
  **A:** Without a busy wait SQLite refuses every other writer at the moment it is blocked, so two processes sharing a file fail on whichever request lands second. A bounded wait lets them share the file.
- **Q:** How many prepared statements does a connection keep?
  **A:** A default, `DEFAULT_STATEMENT_CACHE`, applies when no count is given.

## Referenced by

Transaction callback entry applies the shared scope guard from [[Std Db Driver]] before settlement:
retained handles expire, and query and execute share exclusive command admission.

[[src/Std/_MOC]] · [[Std Db Driver]] · [[Std App Database]] · [[Pudu SQLite Bridge]]

## Usage and runtime requirements

```pudu
import Std.Db.Driver as Driver
import Std.Db.Sqlite as Sqlite

fn example() -> Result[Driver.Rows, Driver.Error] {
  let client = Driver.connect(&[Sqlite.driver()], "sqlite::memory:", 1) ?
  let outcome = Driver.query(&client, "SELECT ? AS message, ? AS payload",
    &[Driver.TextValue("connected"), Driver.BytesValue(bytesOf([0u8, 255u8]))])
  let closed = Driver.close(&client)
  match closed {
    case Err(problem) => Err(problem)
    case Ok(_) => outcome
  }
}
```

The real SQLite shared library must be available to the POSIX loader (`libsqlite3.so.0`,
`libsqlite3.dylib`, or `libsqlite3.so`). The compiler ships the adapter, not SQLite itself.
SQLite is loaded only when connecting. There are no shell commands, SQL interpolation, or
subprocess connections. Filenames are literal after `sqlite:`; percent escapes are not decoded.
Foreign-key enforcement follows SQLite defaults; set `PRAGMA foreign_keys = ON` explicitly where
required. Statements with trailing non-whitespace after the first statement are refused, including
trailing comments after a semicolon. Multi-statement scripts need explicit separate calls.

**Two processes can share one file.** Every connection sets `PRAGMA busy_timeout` to five seconds
when it opens, so a statement that finds another connection's write lock waits for it rather than
being refused at once. Without that, two worker processes on one file fail whichever write lands
second. A lock held past the wait is refused with category `busy`.

**A status says what it means.** SQLite's primary result code, taken from the low byte of an extended
code, selects a category and a message from one table: `busy` for a lock, `constraint` for a violated
constraint, `readonly`, `io`, `corrupt`, `full`, and `unavailable` for a library or file that cannot
be opened. The numeric code is kept in `code`. A code the table does not name keeps category
`operation` and states its number.

The write command is `SQLITE_DONE <rowid> <changes>`: its last word is the changed-row count, and
`affected` and `lastInsertRowid` read it. Integers remain Int64, SQL NULL
remains NullValue, and empty blobs/text remain distinct. Decimal parameters require an explicit
application storage choice. Standalone BEGIN/COMMIT calls do not reserve a client for one caller;
use the scoped transaction callback to reserve exclusive ownership through settlement.

ABI contracts are based on SQLite's [opening API](https://www.sqlite.org/c3ref/open.html),
[parameter binding](https://www.sqlite.org/c3ref/bind_blob.html),
[statement preparation](https://www.sqlite.org/c3ref/prepare.html), and
[column access](https://www.sqlite.org/c3ref/column_blob.html).
Earlier validation evidence belongs to its original deliveries; current admission evidence is recorded in [[Database Mutex Delivery]].

## Local client admission

The Pudu local connector defaults to 10000 milliseconds and exposes driverWithWait/connectWithWait. Overrides admit 0..3600000 before opening. Query, execute, transaction and close share a finite outer mutex wait; expiry returns admission-timeout with fixed redacted text and executes nothing. Self-reentry returns synchronization. The admitted owner retains the mutex through commands, callback, settlement and native file-lock waiting.
Resolved Grill Log: do not time out scope revocation or release an unfinished transaction. Typed callback failure rolls back before returning; rollback failure retires the connection and retains cleanup evidence. Command, callback, runtime abort and cancellation budgets remain separate work. [[Mutex Admission Fixture]] tests real local contention.
