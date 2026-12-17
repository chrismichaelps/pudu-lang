# Std.Mobile.BackgroundTask

- Mirror: `packages/pudu/v0.1/lib/Std/Mobile/BackgroundTask.pudu`
- Layer: Mobile System Services (depends on `Std.Mobile.Stream`)

## Purpose

Schedules and cancels periodic OS-managed background tasks (`BGTaskScheduler` on iOS, `JobScheduler` on Android) over `BG_TASK = 177` / `View.BgTaskFired`.

## Grill Log

- **Q:** What minimum interval is enforced?
  **A:** Resolved. `schedule` clamps `minIntervalSec` to at least `900u32` (15 minutes, matching iOS `BGAppRefreshTaskRequest` and Android `JobInfo` minimums), while `cancel` sends `0u32`.

## Referenced by

[[src/Std/_MOC]]
