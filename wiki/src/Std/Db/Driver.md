---
type: module
path: "@root/lib/Std/Db/Driver.pudu"
fidelity: Active
tags: [module, stdlib, database, drivers]
aliases: [Std Db Driver]
---
# Std Db Driver

## Purpose and interface
Backend-neutral Value, Column, Rows, Error, Client and Driver records. A driver owns URI schemes, placeholders and opening a client; clients own bound-query, fixed-statement and close callbacks. Explicit connect selects exactly one matching driver from a caller-supplied array; zero matches or ambiguous matches fail. No global registry, fallback driver or SQL rewriting. Each driver declares an `engine` kind (`Postgresql`, `Sqlite` or `Custom(Str)`) and a `capabilities` record; `plainCapabilities()` states none. Code above the driver branches on a stated capability, never on a driver's name. Custom drivers can adapt SQL or other databases without PostgreSQL types. All callbacks propagate typed errors and own resource cleanup; clients must serialize or pool concurrent calls and close admission safely.

Also exported: `Capabilities`, `Engine`, `Placeholders`, `ask`, `error` and `run`.

## Resolved Grill Log
- **Q:** Make PostgreSQL session types mandatory for every database? **A:** No; the public driver seam uses independent values and callbacks.
- **Q:** Rewrite SQL to pretend dialects are identical? **A:** No; the selected driver declares its placeholder convention, and the caller writes its dialect.
- **Q:** Advertise drivers that have no implementation? **A:** No; third-party drivers are supported through the contract, but only concrete adapters are listed as bundled.
- **Q:** Branch on a driver's name to decide behavior? **A:** No. Engines are dispatched by kind through a factory table, and behavior by stated capability, not by driver name.

## Grill Log

- **Q:** Why is a transaction a separate type from a client?
  **A:** A client's query may run on any free connection, while everything asked of a transaction must stay on the one connection the transaction is running on.
- **Q:** Do values keep their kind across the driver boundary?
  **A:** Yes. Drivers receive typed values and bind them separately from the statement text.
- **Q:** What does a driver do at shutdown?
  **A:** It owns its own synchronization, closes admission first, and then releases its resources.

## Referenced by
[[src/Std/_MOC]] · [[Std App Database]] · [[Std Db]] · [[architecture/STDLIB]]

## Extension contract

A package provides a `Driver` value whose `open(uri, capacity)` establishes real backend resources
and returns a `Client`. Client callbacks accept SQL plus typed values, never SQL assembled from
parameter text. They translate backend failures into `Error` while preserving native codes when
available. Opening failure cleans partial resources. Closing must stop admission, wake waiters,
and safely retire active operations; repeated closes must not double-release native handles.
A client may use a bounded pool or serialize an embedded connection. Capacity is a positive upper
bound, not a requirement to open that many resources for an embedded database.

Placeholder metadata describes syntax; it does not convert dialects. Result cells may remain text
when the driver cannot establish a lossless native mapping. SQL NULL is always `NullValue`.
`nativeType` is optional driver metadata, not a PostgreSQL OID required of every implementation. A text cell is read
as a typed value only when the server's stated native type of its column says so, which [[Std Db Row]] checks.
`Capabilities` states three things a driver may offer: `advisoryLock` (a lock that ends with the transaction), `clock`
(the expression that reads the database's clock as whole microseconds since the epoch, so programs on several machines
that share a table compare times with the database's clock), and `skipLocked` (the suffix of a select that locks the
rows it answers and passes over rows another transaction holds). A driver that offers none of them states none.
The core does not parse vendor connection options, select a hidden driver, or promise portable SQL.

[[Std Db Row]] supplies named/indexed access, exact typed readers and cardinality-aware mapping over these backend-neutral results.

## Guarded transaction scopes

`scoped(held, action)` lends a guarded transaction for one action. Query and execute use the same
mutex, check live admission under that mutex, and hold it until the command returns. Revocation
takes that mutex after either typed outcome and precedes driver settlement. Retained handles return
category `expired` without invoking either original callback. Concurrent calls serialize.
`transaction(client, action)` applies this guard even to an explicitly supplied client. Bundled
callback entries also apply it so direct callback use retains the same boundary. Synchronization
failures stay typed; failed revocation preserves any primary failure and appends its cleanup cause.

Resolved Grill Log: revoke after both outcomes; command admission and revocation share the lock;
do not claim cleanup after runtime abort or forced cancellation. See [[Application Maturity]] and
[[Uses Database Transaction Scope]].

## Joined scope retirement

After normal or typed-failed action return, revocation joins admitted commands and sets live false. Close the private gate, join any expired-handle entrant, then dispose the private cell. Missing acquisition of this never-reused private gate means expired; other synchronization errors remain typed. Retained Tx values require no registry tombstones. Preserve successful/failed outcomes and attach cleanup failures to a primary failure. Resolved Grill Log: retire only after revocation; never time out settlement or dispose state while an admitted owner may access it. Runtime abort cleanup remains separate.
