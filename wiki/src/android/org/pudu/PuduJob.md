---
type: module
path: "@root/packages/pudu/v0.1/android/org/pudu/PuduJob.java"
fidelity: Active
domain: "[[Android Host]]"
subsystem: "[[Android Host]]"
tags: [module, android, background, jobs]
aliases: [Android Job]
---

# PuduJob

## Purpose and interface

Periodic background jobs on the Android host, scheduled through the platform's job scheduler. The job service is declared in the application manifest and is guarded by the job-binding permission, so only the system can bind it. The program side is [[Std Mobile BackgroundTask]], whose `BG_TASK = 177` request reaches this class through [[PuduBridge]].

```java
final class PuduJob extends JobService
static void schedule(tag, seconds, flags, id)
```

`schedule` takes the request's tag, the period in seconds, a flags word and the job's id.

## Behaviour

- A period of 0 cancels the job for the id.
- Any other period schedules a periodic job. The flags give the network and charging constraints the job waits for.
- The job's number comes from a hash of the id. When another task already holds that number, the next free number is taken.
- A task that already exists for the id keeps its number when it is scheduled again.
- When the job fires, it reports BG_TASK_FIRED through [[PuduLater]] and ends at once.
- With no job scheduler on the device, a schedule answers `Unsupported` through [[PuduRefusal]].
- When the system does not accept the schedule, the request answers `Declined` through [[PuduRefusal]]. A cancel is never refused.
- Each refusal carries the request's tag and the task's id as the subject.
- The system chooses when the job runs. The minimum period is 15 minutes, and the job does not run before the system's chosen time within that period.

## Invariants

- One task exists for each id.
- Two tasks of this program never share a job number.
- A cancel names the job number that the schedule for the same id created.

## Negative Logic

- No exact timing. The system chooses the run time.
- No retry of a fire. The job ends after it reports, and the program schedules it again if it needs another run.
- No work inside the job. The fire is only a report, and the program does its work when it runs in front.

## Dependencies and consumers

Depends on the platform's job scheduler and `JobService`, the manifest entry with the job-binding permission, [[PuduLater]] and [[PuduRefusal]]. Called by [[PuduBridge]]. Program side: [[Std Mobile BackgroundTask]]. The refusal is decoded by [[Std Mobile Unavailable]].

## Resolved Grill Log

Resolved 2026-12-24, refs #1301.

- **Q:** Why hash the id into the job number? **A:** The number must be the same on every call, so a cancel names the job that a schedule created. [[PuduNotify]] follows the same rule for its alarms.
- **Q:** Why take the next free number on a collision rather than replace the task? **A:** Two ids can hash to one number. The second task must not replace the first. A task that already exists keeps its number, so a reschedule does not move it.
- **Q:** Why does the job end at once after it reports? **A:** The report is the whole of the job's work. The program does its own work when it next runs in front, so the job holds no time it does not need.

## Referenced by

[[src/android/_MOC]] · [[PuduBridge]] · [[PuduLater]] · [[PuduRefusal]] · [[PuduNotify]] · [[Std Mobile BackgroundTask]] · [[Std Mobile Unavailable]]
