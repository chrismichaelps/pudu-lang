---
type: module
path: "@root/lib/Std/App/Jobs/Crew.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, application, scheduling, background, workers]
aliases: [Std App Jobs Crew]
---
# Std App Jobs Crew
## Purpose
The workers that run a queue's jobs while a service runs: how many there are, how they claim work, how an attempt is kept alive, and how a stop leaves unfinished work for another instance.
## Interface
`stage(queue, handlers, settings)` — a lifecycle stage that starts a crew when the service starts and closes it when the service stops. It is started after the database it uses and so stopped before it.

`Settings` — the number of workers, how often an idle crew asks for work, the lease a claim holds, the grace a stop allows running attempts, and a `told` function that receives an `Event` for each thing that happens. `standard()` gives four workers, a poll every second, a thirty-second lease, and ten seconds of grace.

`Happening` — what an `Event` reports: an attempt began, completed, was postponed (`Delayed`), was set aside, was lost because its lease had gone, or the queue could not be reached (`Unreachable`).

A crew takes only the kinds it has a handler for, so two versions of a service can share one queue and each runs the kinds it knows.
## Governance and algorithm
**A claim is a lease.** A worker that takes a job holds it for the lease, and a holder that says nothing loses it when the lease runs out. The lease is therefore also how long a job waits when the instance that held it is gone. Every claimed attempt is renewed about three times per lease, so a slow queue answer costs one renewal rather than the job. The renewal that the queue refuses stops the attempt, and the attempt is not finished by a worker that no longer holds it.

**A job is taken only by the crew that claimed it.** Every ending carries the holder and the attempt number, and the queue accepts it only when both still match. An attempt whose claim was taken by another worker reports as lost and changes nothing, so a stale worker cannot overwrite a newer one.

**Retries wait by policy.** An attempt that answers with a retryable fault is postponed by the kind's retry policy, with the jitter the policy names. A kind with no attempts left is buried. A repeating job is never buried: when it runs out of attempts it waits for its next calendar or interval time and keeps its last reason.

**An attempt that crashes is spent.** The work runs under a guard that turns a crash into an answer. A crash becomes a retryable fault, and a job whose attempts have all been spent by workers that never reported an ending is set aside rather than run again, so a job that brings down every worker that takes it stops taking them down.

**A stop drains before it cancels.** Closing a crew first stops taking new work, then waits up to the grace for running attempts to finish. Attempts still running are then asked to stop, and the crew waits again. Attempts that do not stop keep their leases until they run out, and another instance takes them. A stop therefore never reports success while an attempt it started is still holding a claim it cannot release. A stop interrupted by the work itself is recorded as a postponement that gives back the attempt it spent, so an interrupted job is not counted against its retries.

**The queue that does not answer is asked again within the lease.** Ending an attempt is retried with the standard retry policy for as long as the lease would still hold. After that the job is left to another instance, which is safer than a report that arrives after another worker took the job.

**Settings are checked before a thread starts.** A crew with no workers, a lease under a tenth of a second, a poll under a millisecond, or a kind with a repeated name is refused when the stage starts, so a bad setting is reported at start and not discovered on the first job.

**Repeating jobs are registered once on start.** Each repeating handler inserts its row under its kind, so every instance that starts the crew registers the same job and one row runs each firing.
## Grill Log
- **Q:** Let a stopped crew cancel its running attempts at once? **A:** No; the grace comes first. _Rationale:_ most attempts finish within a short time, and cancelling them at once turns every deploy into a set of retries. _Rejected:_ immediate cancellation on stop.
- **Q:** Let an attempt still running at a stop keep its claim? **A:** Only until its lease runs out. _Rationale:_ a claim the worker cannot release must expire, so another instance can take the job; holding it forever would strand the job with a process that is leaving. _Rejected:_ releasing claims by force, which the queue cannot tell from a crash.
- **Q:** Retry a job whose workers all crashed? **A:** No, after its attempts are spent it is set aside. _Rationale:_ a job that takes down each worker that runs it must stop being given to workers. _Rejected:_ unlimited retries of a crashing job.
- **Q:** Bury a repeating job after its attempts? **A:** No; it waits for its next time. _Rationale:_ burying a schedule removes it, and a schedule that disappears is noticed late. _Rejected:_ burying repeating jobs.
- **Q:** Let a worker finish a job it no longer holds? **A:** No; the queue checks holder and attempt. _Rationale:_ a worker whose lease was taken would otherwise overwrite the result of the worker that replaced it. _Rejected:_ last-writer-wins endings.
## Referenced by
[[src/Std/_MOC]] · [[Std App Jobs]] · [[Std App Stage]] · [[Std App Jobs Table]] · [[Std Concurrent]]
