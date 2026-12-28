---
type: module
path: "@root/lib/Std/App/Shared/Table.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, application, state, database]
aliases: [Std App Shared Table]
---
# Std App Shared Table
## Purpose
A [[Std App Shared]] store kept in a database table, so every instance of a service that opens the same database reads and writes the same texts and counts.
## Interface
`migration(version)` — the migration that creates the `shared_entries` table under the number the program gives it, applied before the store is used. `store(database)` — the store over the database. `TABLE` — the table's name.
## Governance and algorithm
**Each operation is one statement.** Read, write, add, swap, extend, remove, take and sweep are each one statement, so the database decides every race between instances. A swap that expects a text is one update that matches the expected text, which is the compare-and-set a shared store needs.

**Expiry is a column compared with the database clock.** Each row holds the microsecond of the database clock at which it stops being there. Reads and writes compare that column with the clock in the statement, so instances with skewed machine clocks agree on what has expired. An engine without a clock function is given this machine's clock in the statement text.

**A rate is spent inside one statement.** A take inserts or updates one row and reports, in the same statement, whether the count fitted and how far away the moment is. The row is left as it was when the count does not fit, so a refused count changes nothing.

**Reads of expired rows answer nothing.** A read selects only rows whose expiry is later than the clock, so an expired text is not returned even before a sweep removes it.

**Sweeps are bounded.** A sweep removes at most the number it is asked for, chosen in the statement and locked where the engine supports it, and reports how many it removed.

**Statements are written per engine.** Each statement is spelled once for the engine's placeholder style and locking clause when the store is built, so no statement is rebuilt on each call.
## Grill Log
- **Q:** Read a rate, then write it? **A:** No; one statement counts and reports. _Rationale:_ two statements let two instances both see room for the last count. _Rejected:_ read-then-write counting.
- **Q:** Trust each instance's clock for expiry? **A:** No; the database clock where it has one. _Rationale:_ skewed clocks would make one instance see a text the other has already let go. _Rejected:_ machine clocks as the only clock.
- **Q:** Remove an expired text on read? **A:** No; reads skip it and a sweep reclaims it. _Rationale:_ a read that writes adds a write to every read of an expired name. _Rejected:_ delete-on-read.
## Referenced by
[[src/Std/_MOC]] · [[Std App Shared]] · [[Std App Jobs Table]] · [[Std App Database]] · [[Std Db Migrate]]
