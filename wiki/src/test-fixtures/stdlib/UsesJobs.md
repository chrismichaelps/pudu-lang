---
type: module
path: "@root/test-fixtures/stdlib/UsesJobs.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, app, jobs, queue, database]
aliases: [Uses Jobs]
---

# Uses Jobs

## Purpose and interface

Executable fixture for [[Std App Jobs]], the database job queue, with [[Std App Jobs Table]] as its store and [[Std App Jobs Crew]] as its workers. Its exported `main` returns the number of held assertions and runs against an in-memory database unless `PUDU_FIXTURE_DATABASE` names another.

The fixture runs five groups of checks. The queue group sends, claims, renews, postpones, buries, revives and discards jobs directly, and checks the statuses and payload text each step returns, including a payload with quotes and non-ASCII text. The transaction group checks that a job sent inside a transaction is kept only when the transaction commits. The crew group runs one crew over jobs that finish, are retried, fail, crash, run past their attempt limit, or do not read as their type, and checks the set-aside reasons and the event log. The shared group runs three crews on one queue with a holder whose claim is abandoned, a job that kills each worker that takes it, and a stop during a long job. The repeating group checks interval and calendar kinds across two instances, and the refusals for an empty crew, a duplicate kind, and an invalid calendar or interval.

Time-based checks wait for the crews with a fixed patience and short polls, so the test measures what the crews do rather than the machine's speed. The fixture clears the table between its queue checks and its crew checks.

## Grill Log

- **Q:** Should a job whose payload does not read be retried? **A:** No. The fixture asserts that a payload of the wrong type is recorded as set aside with a payload reason, since no retry changes the text.
- **Q:** Should two instances of a repeating job both keep a row? **A:** No. The fixture starts two crews with the same repeating kinds and asserts that the queue holds one waiting row for each kind.
- **Q:** Should a stopped crew leave a job in flight? **A:** The fixture asserts that a stop during a long job either ends it or leaves it for another crew to take after its lease. It does not require the job to complete.

## Referenced by

[[Std App Jobs]] · [[Std App Jobs Table]] · [[Std App Jobs Crew]]
