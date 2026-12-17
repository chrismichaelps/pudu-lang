---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Desktop/Lifecycle.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, desktop, lifecycle, notifications]
aliases: [Std Desktop Lifecycle]
---
# Std Desktop Lifecycle

## Purpose and interface

Desktop application lifecycle phases, persisted state restoration, and scheduled local notifications
with cancellation, built cleanly over [[Std Desktop Storage]], [[Std Desktop System]], and
[[Std Desktop Webview]].

Exports:
- `type Phase = Foreground | Background | Suspended`
- `type Scheduled = { id: Str, title: Str, body: Str, subtitle: Str, silent: Bool, deliverAtMs: Int }`
- `type Scheduler = { pending: Array[Scheduled] }`
- `emptyScheduler() -> Scheduler`
- `schedule(scheduler: &Scheduler, item: Scheduled) -> Scheduler`
- `cancel(scheduler: &Scheduler, id: Str) -> Scheduler`
- `due(scheduler: &Scheduler, nowMs: Int) -> (Scheduler, Array[Array[Str]])`
- `phaseOf(event: &Webview.Event) -> Option[Phase]`
- `saveState(store: &Storage.Store, state: Str) -> Result[(), Storage.StorageError]`
- `restoreState(store: &Storage.Store) -> Result[Option[Str], Storage.StorageError]`
- `clearState(store: &Storage.Store) -> Result[(), Storage.StorageError]`

## Invariants and negative logic

- `schedule` replaces any pending notification with the same `id` so rescheduling never duplicates alerts.
- `due` returns every notification with `deliverAtMs <= nowMs` as `System.notify` records ready for `App.tick`, removing them from the returned `Scheduler`.
- `phaseOf` maps power suspend/resume and window focus events to `Phase` via a `const` power-kind map.
- State restoration stores under a reserved key in `Storage.Plain` so restarts recover cleanly without corrupting user keys.

## Resolved Grill Log

- **Q:** Why drive scheduled notifications through `Scheduler.due` + `App.tick` instead of spawning background timers per notification? **A:** `App.run` already pumps every 250 ms and calls `App.tick` with monotonic `now`; a pure `Scheduler` is deterministic, cancellable, and testable with zero threads or OS timer drift. _Rejected:_ per-notification OS timer threads.

## Dependencies and consumers

Uses [[Std Desktop Storage]], [[Std Desktop System]], and [[Std Desktop Webview]]. Consumed by desktop applications.

## Grill Log

- **Q:** What happens when a notification is scheduled under an existing id?
  **A:** The new one replaces the pending notification with that id, so an id never has two pending entries.
- **Q:** When are scheduled notifications delivered?
  **A:** Popping returns every notification due at the supplied time, and the scheduler keeps the rest pending.

## Referenced by

[[src/Std/_MOC]]
