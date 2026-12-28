---
type: module
path: "@root/lib/Std/App/Jobs.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, application, scheduling, background, queue]
aliases: [Std App Jobs]
---
# Std App Jobs
## Purpose
Work a service accepts now and does later, kept where a restart does not lose it and where every instance of the service can take it.
## Interface
A kind of job: its name, how its attempts are spaced, how long one attempt may run, and the work it does with the value it was sent. A value is written as JSON and read back as the type the kind names, so a payload that does not read is set aside instead of reaching the work.

When a job is due: as soon as a worker is free, after a delay, or at most once under a key while an unfinished job holds that key. A repeating job runs `every` interval after it finished, or at the minutes a [[Std Cron]] schedule names in UTC (`calendar`).

The queue is a record of operations: adding a job, claiming jobs for a holder, renewing claims, ending an attempt, listing the set-aside jobs, reviving or discarding one, counting what is held, and reading the queue's clock. The `Queueing` trait wraps those operations with the checks a program should not repeat: names of one to two hundred characters, delays from zero to ten years, and a fresh identifier for each job.

Each attempt ends in one of three ways: it finished, it is postponed until a later time with the reason it gave, or it is buried, which sets the job aside with that reason. A set-aside job is listed, revived to run again with its attempts reset, or discarded.

The `Signal` record is the in-process bell that wakes an idle worker when a job is sent from this process.
## Governance and algorithm
**A job is kept in the store, not in the process that sent it.** A queue that lives in memory loses every job a restart meets. The queue is therefore a record of operations over a store the program chooses, and this module decides nothing about where the store is. The database strategy is [[Std App Jobs Table]]; the workers that run jobs are [[Std App Jobs Crew]].

**A job runs at least once.** A worker can crash after a job's effect and before it reports the ending, and the job is then taken again. Each attempt therefore carries an identifier that is the same in every attempt, so the work can make its effect idempotent. The module does not promise exactly once, because a promise it cannot keep is worse than a stated one.

**Identifiers sort by when they were made.** The identifier is six octets of the clock, most significant first, followed by ten octets from the system's secure random source. Ordering by identifier is ordering by creation, and the random part keeps two instances from producing the same one. Failing to reach the random source fails the send rather than falling back to something guessable.

**Set-aside jobs are kept, not dropped.** A job whose attempts are spent, or whose payload does not read, is moved to a set-aside state with its last reason rather than deleted. A failure that stops being visible is a failure nobody fixes, so the failed list is what a program inspects and revives.

**A repeating job holds one row.** A repeating job is keyed by its kind, so however many instances start a service, one row carries the next firing. Its rule is part of the row, and a change of rule moves the row. A repeating job is never set aside by its own failures: when its attempts are spent it waits for its next time with the reason beside it, which keeps a nightly job from going silent because one night failed.

**Waiting is written as a time, not as a loop.** A delayed job records the time it becomes due, so claiming needs no sleeping in the queue and a job due in ten years costs the same as one due now. The longest wait is ten years, which bounds the arithmetic and is far beyond any retry.

**The clock is shared, not read per process.** Claims are judged against the database's clock where the engine has one, so two instances with skewed machine clocks agree on which job is due. An engine without a clock of its own is given this machine's clock by the table module.

**Measured.** With 200,000 jobs queued on a PostgreSQL database, claiming the next jobs takes 0.2 ms through the due index, so the cost of a long queue is not paid on each claim.
## Grill Log
- **Q:** Keep the queue in the process that sends its jobs? **A:** No. _Rationale:_ a restart loses every unfinished job, and a second instance cannot take work it never heard of. _Rejected:_ an in-memory queue as the default; a queue in the sending process.
- **Q:** Promise that each job runs exactly once? **A:** No; at least once, with an identifier the work can use to become idempotent. _Rationale:_ a worker can crash between an effect and its report, and a promise of exactly once cannot be kept in that gap. _Rejected:_ a stated exactly-once guarantee.
- **Q:** Delete a job whose attempts are spent? **A:** No; set it aside with its reason. _Rationale:_ a failure that is no longer shown is one nobody repairs, and the failed list is what a program reads to decide. _Rejected:_ silent deletion.
- **Q:** Let a repeating job stop after its own failures? **A:** No; it waits for its next time. _Rationale:_ a nightly job that stopped after one bad night is dead until somebody notices its output is missing. _Rejected:_ a failure threshold that retires the job.
- **Q:** Key a repeating job by its kind? **A:** Yes. _Rationale:_ every instance of a service may start the same job, and the kind is the one name they all know, so one row carries the next firing. _Rejected:_ a row per instance.
- **Q:** Give the wait as a delay in the queue? **A:** No; as the time the job becomes due. _Rationale:_ a stored time needs no waiting process, and the claim asks the same question whatever the wait was. _Rejected:_ a sleeping timer per job.
- **Q:** Accept a payload that does not read as its type? **A:** It is set aside at once. _Rationale:_ no retry changes the bytes, so retrying only delays the report. _Rejected:_ retrying a payload that cannot be read.
## Referenced by
[[src/Std/_MOC]] · [[Std App]] · [[Std App Work]] · [[Std App Jobs Crew]] · [[Std App Jobs Table]] · [[Std Cron]]
