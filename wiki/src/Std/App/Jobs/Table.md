---
type: module
path: "@root/lib/Std/App/Jobs/Table.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, application, scheduling, database, queue]
aliases: [Std App Jobs Table]
---
# Std App Jobs Table
## Purpose
The job queue kept in a database table, so that every instance of a service that opens the same database shares one queue and no job is lost to a restart.
## Interface
`migration(version)` — the migration that creates the `background_jobs` table under the number the program gives it. The program applies it before the queue is used.

`queue(database)` — a [[Std App Jobs]] queue over the database. `inside(database, tx)` — the same queue within a transaction the program holds, so a job is kept only when the writes made with it are.

`TABLE` — the table's name.
## Governance and algorithm
**Each operation is one statement.** Every queue operation is a single statement, so no other instance can come between a check and its write. Claiming, renewing, ending and reviving are each one statement with the holder and the attempt number inside it, which is how the queue's fence is enforced by the database rather than by a read beforehand.

**The table has one index for due work and one for set-aside work.** The due index covers every job that is not set aside, ordered by the time it becomes due. The set-aside index covers the rest. A claim reads the head of the due index and never the whole table, so the cost of claiming is the same whatever the number of jobs waiting behind it.

**A unique index enforces the once key.** A job sent under a key holds a unique pair of kind and key while it is unfinished. The index excludes set-aside rows, so a set-aside job no longer blocks a new one under the same key. Reviving a set-aside job is refused while another unfinished job holds its key, so the key stays unique.

**Times are microseconds of the database's clock.** Due times, leases and the time a job was set aside are stored in microseconds of the database clock. An engine without a clock function is given this machine's clock in the statement text. Overdue time is reported in milliseconds, and the clock a worker reads is rounded up so a job taken exactly when it was due is never seen as taken before it.

**The claim locks the rows it chooses, and only those.** The claim selects its rows in a materialized step, locking them where the engine supports skipping locked rows, so two claimers never take the same row and neither waits on the other's choice. The engine's placeholder style and its locking clause are chosen when the statement is written for that engine.

**Reasons are bounded.** A reason kept with a job is cut to two thousand characters, so one long failure message cannot grow the table without limit.

**The table keeps no rows of finished jobs.** A finished attempt deletes its row. The table holds what is waiting, what is running and what has been set aside, and nothing else.

**Measured.** A claim of the next jobs from a queue of 200,000 on a PostgreSQL database takes 0.2 ms through the due index.
## Grill Log
- **Q:** Read the job, then update it, when claiming? **A:** No; one statement chooses and marks the rows. _Rationale:_ two statements leave a window in which another claimer takes the same row. _Rejected:_ select-then-update claiming.
- **Q:** Index every row by due time together? **A:** No; set-aside rows have their own index. _Rationale:_ the claim should not read set-aside rows, and a single index would have to skip them each time. _Rejected:_ one index for both.
- **Q:** Keep a finished job's row for history? **A:** No; it is deleted. _Rationale:_ the queue is a set of work still to do, and history belongs to the program that wants it. _Rejected:_ a completed-jobs table.
- **Q:** Keep the reason of a set-aside job unbounded? **A:** No; cut to two thousand characters. _Rationale:_ a message from a failing dependency can be very large and repeat on every attempt. _Rejected:_ unbounded reasons.
- **Q:** Require the database to have its own clock? **A:** No; a machine clock is used when it has none. _Rationale:_ an engine without a clock function should still run the queue. _Rejected:_ refusing such engines.
## Referenced by
[[src/Std/_MOC]] · [[Std App Jobs]] · [[Std App Database]] · [[Std App Jobs Crew]] · [[Std Db Migrate]]
