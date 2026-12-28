---
type: module
path: "@root/lib/Std/Db/Postgres.pudu"
fidelity: Active
tags: [module, stdlib, database, drivers]
aliases: [Std Db Postgres]
---
# Std Db Postgres

## Purpose and interface
Adapt the existing PostgreSQL protocol and bounded pool to the backend-neutral Driver contract. postgres and postgresql schemes, dollar-number placeholders. Parameters preserve null, text, integer, boolean, decimal, Float64 and bytes; a bytes parameter crosses as its `\x` hexadecimal text form, which the server reads back into exactly those bytes. Returned wire text stays TextValue, and [[Std Db Row]] reads it as a number, decimal, float or boolean only when the column's stated native OID says so, never from the text alone. A `bytea` column (OID 17), whose `\x` hexadecimal cells [[Std Db]]'s `asDriverRows` reads into BytesValue, keeping any other form as text; native OIDs are metadata strings. Its capabilities state `clock` as `extract(epoch from statement_timestamp()) * 1000000` and `skipLocked` as ` for update skip locked`. Checked against a live PostgreSQL 14 server: three bytes, an empty value and a null each round-tripped exactly. Error category and SQLSTATE survive adaptation. Connector URI policy is the explicit ConnectionString subset. Close delegates to Db.closePool. The driver states engine `Postgresql` and a `capabilities.advisoryLock` that yields `select pg_advisory_xact_lock(key)`, a transaction-scoped lock that ends with the transaction; [[Std Db Migrate]] reads that capability rather than the driver's name.

`connect` opens a client on a PostgreSQL connection string.

## Resolved Grill Log
- **Q:** Read a column's kind from its wire text? **A:** Only where the server states the column's native OID, and then through [[Std Db Row]]. _Rejected:_ guessing a number from text that happens to look like one.
- **Q:** Make PostgreSQL session types mandatory for every database? **A:** No; the public driver seam uses independent values and callbacks.
- **Q:** Rewrite SQL to pretend dialects are identical? **A:** No; the selected driver declares its placeholder convention, and the caller writes its dialect.
- **Q:** Advertise drivers that have no implementation? **A:** No; third-party drivers are supported through the contract, but only concrete adapters are listed as bundled.
- **Q:** Branch on a driver's name to decide behavior? **A:** No. Engines are dispatched by kind through a factory table, and behavior by stated capability, not by driver name.

## Grill Log

- **Q:** When is a transaction's advisory lock released?
  **A:** When the transaction ends, whichever way it ends.
- **Q:** Can a capacity limit interrupt work already admitted?
  **A:** No. The limit applies only to admission and never interrupts admitted work.

## Referenced by

Transaction callback entry applies the shared scope guard from [[Std Db Driver]] before settlement:
retained handles expire, and query and execute share exclusive command admission.

[[src/Std/_MOC]] · [[Std App Database]] · [[Std Db]] · [[architecture/STDLIB]]

## Bounded pool admission

The default connector uses the ten-second capacity wait. `driverWithWait(waitMillis)` prepares a connector with an explicit admission limit; `connectWithWait(uri, size, waitMillis)` validates the same policy before parsing or opening. All query, execution and transaction borrows pass that limit through [[Std Db]]'s shared entry. Expiry maps to stable driver category `admission-timeout`; invalid limits map to `configuration`. [[Std App Database]] can use the prepared driver through its ordinary explicit selection seam.

Resolved Grill Log: the setting bounds capacity waiting only and never interrupts an admitted callback or extends the connection-opening deadline.
